import Foundation

struct OAuthToken: Decodable {
    let access_token: String
    let refresh_token: String?
    let expires_in: Int
    let scope: String?
}

enum AccountList: Hashable {
    case subscriptions, playlists
    case videos(String, String)

    var title: String {
        switch self {
        case .subscriptions: "订阅频道"
        case .playlists: "播放列表"
        case .videos(_, let name): name
        }
    }
}

struct YouTubeItem: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let image: URL?
    let destination: Destination

    enum Destination: Equatable {
        case channel(URL), playlist(String), video(URL), unavailable
    }
}

struct YouTubePage {
    let items: [YouTubeItem]
    let next: String?
}

struct YouTubeAPI {
    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                        completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    private let session: URLSession
    init(session: URLSession? = nil) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.timeoutIntervalForRequest = 25
        self.session = session ?? URLSession(configuration: configuration)
    }

    static func tokenRequest(client: DesktopClient, fields: [URLQueryItem]) -> URLRequest {
        var components = URLComponents()
        var items = fields + [.init(name: "client_id", value: client.client_id)]
        if let secret = client.client_secret, !secret.isEmpty {
            items.append(.init(name: "client_secret", value: secret))
        }
        components.queryItems = items
        var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data((components.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").utf8)
        return request
    }

    func exchange(_ attempt: OAuthRequest, code: String) async throws -> OAuthToken {
        try await token(Self.tokenRequest(client: attempt.client, fields: [
            .init(name: "grant_type", value: "authorization_code"),
            .init(name: "code", value: code),
            .init(name: "redirect_uri", value: attempt.redirect),
            .init(name: "code_verifier", value: attempt.verifier)
        ]))
    }

    func refresh(_ credential: GoogleCredential) async throws -> OAuthToken {
        guard let refresh = credential.refreshToken else { throw AccountError.expired }
        return try await token(Self.tokenRequest(client: credential.client, fields: [
            .init(name: "grant_type", value: "refresh_token"),
            .init(name: "refresh_token", value: refresh)
        ]))
    }

    private func token(_ request: URLRequest) async throws -> OAuthToken {
        let (data, status) = try await send(request)
        if status != 200 {
            struct Failure: Decodable { let error: String }
            let reason = try? JSONDecoder().decode(Failure.self, from: data).error
            if reason == "invalid_grant" { throw AccountError.expired }
            if reason == "invalid_client" { throw AccountError.invalidClient }
            throw status >= 500 ? AccountError.network : AccountError.authorization
        }
        guard let token = try? JSONDecoder().decode(OAuthToken.self, from: data),
              !token.access_token.isEmpty, token.expires_in > 0 else { throw AccountError.invalidResponse }
        if let scope = token.scope, !scope.split(separator: " ").contains(Substring(OAuthRequest.scope)) {
            throw AccountError.declined
        }
        return token
    }

    private func send(_ request: URLRequest) async throws -> (Data, Int) {
        do {
            let (data, response) = try await session.data(for: request, delegate: NoRedirect())
            try Task.checkCancellation()
            guard let http = response as? HTTPURLResponse else { throw AccountError.network }
            return (data, http.statusCode)
        } catch {
            try Task.checkCancellation()
            throw AccountError.network
        }
    }

    private struct ResultPage: Decodable {
        struct Item: Decodable {
            struct Snippet: Decodable {
                struct Resource: Decodable { let channelId: String?; let videoId: String? }
                struct Thumbnail: Decodable { let url: URL? }
                let title: String
                let videoOwnerChannelTitle: String?
                let customUrl: String?
                let thumbnails: [String: Thumbnail]?
                let resourceId: Resource?
                var image: URL? {
                    let url = thumbnails?["medium"]?.url ?? thumbnails?["default"]?.url
                    guard let url, url.scheme == "https", let host = url.host,
                          ["i.ytimg.com", "yt3.ggpht.com", "yt3.googleusercontent.com"].contains(host)
                    else { return nil }
                    return url
                }
            }
            struct Details: Decodable { let itemCount: Int? }
            let id: String
            let snippet: Snippet
            let contentDetails: Details?
        }
        let items: [Item]
        let nextPageToken: String?
    }

    // nil selects the authenticated user's channel. Playlist items are
    // retrieved by ID so private list contents also work without web cookies.
    static func listRequest(_ list: AccountList?, page: String?, accessToken: String) -> URLRequest {
        let endpoint: String
        var items = [URLQueryItem(name: "maxResults", value: "50")]
        var part = "snippet"
        switch list {
        case nil: endpoint = "channels"
        case .subscriptions:
            endpoint = "subscriptions"
            items.append(.init(name: "order", value: "alphabetical"))
        case .playlists:
            endpoint = "playlists"
            part = "snippet,contentDetails"
        case .videos(let id, _):
            endpoint = "playlistItems"
            items.append(.init(name: "playlistId", value: id))
        }
        if endpoint != "playlistItems" { items.append(.init(name: "mine", value: "true")) }
        if let page { items.append(.init(name: "pageToken", value: page)) }
        items.append(.init(name: "part", value: part))
        let url = URL(string: "https://youtube.googleapis.com/youtube/v3/")!
            .appendingPathComponent(endpoint).appending(queryItems: items)
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        return request
    }

    func fetch(_ list: AccountList?, page: String?, accessToken: String) async throws -> YouTubePage {
        let (data, status) = try await send(Self.listRequest(list, page: page, accessToken: accessToken))
        return try Self.decode(data, status: status, list: list)
    }

    static func decode(_ data: Data, status: Int, list: AccountList?) throws -> YouTubePage {
        if status == 401 { throw AccountError.expired }
        if status == 403 || status == 429 {
            let body = String(decoding: data.prefix(16384), as: UTF8.self)
            if body.contains("accessNotConfigured") || body.contains("SERVICE_DISABLED") { throw AccountError.apiDisabled }
            if status == 429 || body.contains("quotaExceeded") || body.contains("dailyLimitExceeded") { throw AccountError.quota }
            if body.contains("youtubeSignupRequired") { throw AccountError.missingChannel }
            throw AccountError.access
        }
        guard status == 200 else { throw status >= 500 ? AccountError.network : AccountError.invalidResponse }
        guard let result = try? JSONDecoder().decode(ResultPage.self, from: data) else { throw AccountError.invalidResponse }
        let rows = result.items.compactMap { item -> YouTubeItem? in
            let info = item.snippet
            let destination: YouTubeItem.Destination
            let detail: String
            switch list {
            case nil, .subscriptions:
                let id = info.resourceId?.channelId ?? item.id
                guard let url = YouTube.channel(id) else { return nil }
                destination = .channel(url)
                detail = info.customUrl ?? ""
            case .playlists:
                destination = .playlist(item.id)
                detail = item.contentDetails?.itemCount.map { "\($0) 个视频" } ?? ""
            case .videos:
                detail = info.videoOwnerChannelTitle ?? ""
                if let id = info.resourceId?.videoId, YouTube.isVideoID(id) {
                    destination = .video(YouTube.home.appendingPathComponent("watch").appending(queryItems: [.init(name: "v", value: id)]))
                } else { destination = .unavailable }
            }
            return YouTubeItem(id: item.id, title: info.title, subtitle: detail, image: info.image, destination: destination)
        }
        if list == nil && rows.isEmpty { throw AccountError.missingChannel }
        return YouTubePage(items: rows, next: result.nextPageToken)
    }
}
