import AppKit
import Combine
import UniformTypeIdentifiers

@MainActor
final class YouTubeAccount: ObservableObject {
    enum Phase { case idle, browser, exchanging }
    @Published private(set) var phase = Phase.idle
    @Published private(set) var profile: YouTubeItem?
    @Published private(set) var profileError: AccountError?
    @Published private(set) var accountID = UUID()
    @Published private(set) var error: AccountError?
    @Published private var saved: GoogleCredential?
    @Published private var access: OAuthToken?
    private var validUntil = Date.distantPast
    private let authorization = BrowserAuthorization()
    private let api: YouTubeAPI
    private var exchange: Task<Void, Never>?
    private var renewal: Task<String, Error>?

    var configured: Bool { saved != nil }
    var connected: Bool { saved?.refreshToken != nil || access != nil }
    var sessionOnly: Bool { access != nil && saved?.refreshToken == nil }
    private let persist: (GoogleCredential?) throws -> Void

    init(api: YouTubeAPI = YouTubeAPI(),
         load: () throws -> GoogleCredential? = GoogleCredential.load,
         persist: @escaping (GoogleCredential?) throws -> Void = GoogleCredential.store) {
        self.api = api
        self.persist = persist
        do { saved = try load() }
        catch { self.error = .storage }
    }

    func configure(with data: Data) {
        guard phase == .idle, !connected else { return }
        do {
            let client = try DesktopClient.parse(data)
            try replace(with: GoogleCredential(client: client))
        } catch { self.error = error as? AccountError ?? .invalidClient }
    }

    func importClient() {
        let panel = NSOpenPanel()
        panel.title = "导入 Google 桌面应用 OAuth 客户端"
        panel.prompt = "导入"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size <= 128 * 1024, let data = try? Data(contentsOf: url) else {
            error = .invalidClient
            return
        }
        configure(with: data)
    }

    func signIn(openBrowser: @escaping (URL) -> Bool = { NSWorkspace.shared.open($0) }) {
        guard let client = saved?.client, phase == .idle, !connected else { return }
        error = nil
        phase = .browser
        authorization.start(client: client, open: openBrowser) { [weak self] result in
            guard let self, self.phase == .browser else { return }
            NSApp?.activate(ignoringOtherApps: true)
            NSApp?.mainWindow?.makeKeyAndOrderFront(nil)
            switch result {
            case .failure(let failure):
                self.phase = .idle
                self.error = failure
            case .success(let (attempt, code)):
                self.phase = .exchanging
                self.exchange = Task { [weak self] in
                    guard let self else { return }
                    do {
                        let token = try await self.api.exchange(attempt, code: code)
                        try Task.checkCancellation()
                        let refresh = token.refresh_token.flatMap { $0.isEmpty ? nil : $0 }
                        let credential = GoogleCredential(client: client, refreshToken: refresh)
                        try self.persist(credential)
                        self.saved = credential
                        self.cache(token)
                        self.accountID = UUID()
                    } catch {
                        guard !Task.isCancelled else { return }
                        self.error = error as? AccountError ?? .authorization
                    }
                    self.phase = .idle
                    self.exchange = nil
                }
            }
        }
    }

    func cancelSignIn() {
        authorization.cancel()
        exchange?.cancel()
        exchange = nil
        phase = .idle
    }

    func signOut(removeClient: Bool = false) {
        do {
            try replace(with: removeClient ? nil : saved.map { GoogleCredential(client: $0.client) })
        } catch { self.error = .storage }
    }

    private func replace(with credential: GoogleCredential?) throws {
        try persist(credential)
        cancelSignIn()
        renewal?.cancel()
        renewal = nil
        saved = credential
        access = nil
        profile = nil
        profileError = nil
        error = nil
        accountID = UUID()
    }

    private func cache(_ token: OAuthToken) {
        access = token
        validUntil = Date().addingTimeInterval(TimeInterval(token.expires_in) - 60)
    }

    // Profile and list loads may begin together on launch. They share one refresh.
    private func accessToken() async throws -> String {
        if let access, validUntil > Date() { return access.access_token }
        if let renewal { return try await renewal.value }
        guard var credential = saved, credential.refreshToken != nil else { throw AccountError.expired }
        let id = accountID
        let task = Task<String, Error> {
            let token = try await api.refresh(credential)
            try Task.checkCancellation()
            guard id == accountID else { throw CancellationError() }
            if let refresh = token.refresh_token, !refresh.isEmpty, refresh != credential.refreshToken {
                credential.refreshToken = refresh
                try persist(credential)
                saved = credential
            }
            cache(token)
            return token.access_token
        }
        renewal = task
        defer { if id == accountID { renewal = nil } }
        return try await task.value
    }

    func loadProfile() async {
        guard connected else { return }
        let id = accountID
        profileError = nil
        do {
            let page = try await fetch(nil)
            guard id == accountID else { return }
            profile = page.items.first
        } catch {
            if id == accountID && !Task.isCancelled { profileError = error as? AccountError ?? .network }
        }
    }

    func fetch(_ list: AccountList?, page: String? = nil) async throws -> YouTubePage {
        let id = accountID
        do {
            for attempt in 0...1 {
                let token = try await accessToken()
                try Task.checkCancellation()
                guard accountID == id else { throw CancellationError() }
                do {
                    let result = try await api.fetch(list, page: page, accessToken: token)
                    guard accountID == id else { throw CancellationError() }
                    return result
                } catch AccountError.expired where attempt == 0 {
                    guard accountID == id else { throw CancellationError() }
                    if access?.access_token == token { validUntil = .distantPast }
                }
            }
            throw AccountError.expired
        } catch AccountError.expired {
            if accountID == id {
                signOut()
                if error == nil { error = .expired }
            }
            throw AccountError.expired
        }
    }
}
