import Foundation

private final class MockGoogle: URLProtocol {
    static var grants = 0
    static var revoked = false
    static var rejectOnce = false

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        let url = request.url!
        var status = 200
        let body: String
        if url.host == "oauth2.googleapis.com", url.path == "/token", request.httpMethod == "POST" {
            Self.grants += 1
            if Self.revoked {
                status = 400
                body = #"{"error":"invalid_grant"}"#
            } else {
                body = #"{"access_token":"mock-access","refresh_token":"mock-refresh","expires_in":3600,"scope":"https://www.googleapis.com/auth/youtube.readonly"}"#
            }
        } else if url.host == "youtube.googleapis.com", request.value(forHTTPHeaderField: "Authorization") == "Bearer mock-access" {
            if Self.rejectOnce {
                Self.rejectOnce = false
                status = 401
                body = "{}"
            } else {
                switch url.lastPathComponent {
                case "channels":
                    body = #"{"items":[{"id":"UCYO_jab_esuFRV4b17AJtAw","snippet":{"title":"My Channel","customUrl":"@mine"}}]}"#
                case "subscriptions":
                    body = #"{"items":[{"id":"sub01","snippet":{"title":"Subscription","resourceId":{"channelId":"UCYO_jab_esuFRV4b17AJtAw"}}}],"nextPageToken":"more"}"#
                case "playlists":
                    body = #"{"items":[{"id":"PL1","snippet":{"title":"My playlist"},"contentDetails":{"itemCount":2}}]}"#
                case "playlistItems":
                    body = #"{"items":[{"id":"item","snippet":{"title":"Movie","resourceId":{"videoId":"aqz-KE-bpKQ"}}},{"id":"gone","snippet":{"title":"Unavailable"}}]}"#
                default: fatalError("Unexpected API path")
                }
            }
        } else { fatalError("Unexpected HTTP request") }
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

extension Checks {
    private static func fields(_ url: URL) -> [String: String] {
        Dictionary(uniqueKeysWithValues: URLComponents(url: url, resolvingAgainstBaseURL: false)!.queryItems!.map { ($0.name, $0.value ?? "") })
    }

    @MainActor static func checkAccounts() async throws {
        let data = Data(#"{"installed":{"client_id":"123-xyz.apps.googleusercontent.com","client_secret":"test+only","auth_uri":"https://example.org","token_uri":"https://example.org"}}"#.utf8)
        let client = try DesktopClient.parse(data)
        expect(client.client_id == "123-xyz.apps.googleusercontent.com", "desktop client")
        for invalid in ["{}", #"{"web":{"client_id":"123.apps.googleusercontent.com"}}"#, #"{"installed":{"client_id":"invalid"}}"#] {
            expect((try? DesktopClient.parse(Data(invalid.utf8))) == nil, "reject invalid client")
        }
        let auth = OAuthRequest(client: client, port: 4567)
        let other = OAuthRequest(client: client, port: 4567)
        expect(auth.verifier != other.verifier && auth.state != other.state && auth.verifier.count == 43, "per-login randomness")
        expect(OAuthRequest.challenge(for: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk") == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM", "RFC 7636 challenge")
        let query = fields(auth.url)
        expect(auth.url.host == "accounts.google.com" && auth.url.path == "/o/oauth2/v2/auth", "Google origin")
        expect(query["scope"] == OAuthRequest.scope && query["response_type"] == "code", "read only")
        expect(query["code_challenge_method"] == "S256" && query["state"] == auth.state, "PKCE and state")
        expect(query["redirect_uri"] == "http://127.0.0.1:4567/" && query["access_type"] == "offline", "loopback and offline")
        expect(query["client_secret"] == nil && query["code_verifier"] == nil, "nothing private in browser")
        let host = "HTTP/1.1\r\nHost: 127.0.0.1:4567"
        let valid = "GET /?state=\(auth.state)&code=test%2Bcode \(host)"
        expect(auth.callback(valid) == .success("test+code"), "valid code")
        expect(auth.callback("GET /?state=\(auth.state)&error=access_denied \(host)") == .failure(.declined), "denied")
        for bad in [valid.replacingOccurrences(of: "4567", with: "4568"), valid.replacingOccurrences(of: "GET", with: "POST"),
                    valid.replacingOccurrences(of: auth.state, with: other.state),
                    "GET /?code=x \(host)", "GET /?state=\(auth.state)&code=x&code=y \(host)",
                    "GET /?state=\(auth.state)&code=x&error=e \(host)", "GET /favicon.ico \(host)",
                    "GET /?state=\(auth.state)&state=wrong&code=x \(host)"] {
            expect(auth.callback(bad) == nil, "ignore unrelated callback")
        }
        let token = YouTubeAPI.tokenRequest(client: client, fields: [.init(name: "code", value: "a&b+c")])
        expect(token.httpMethod == "POST" && token.url?.absoluteString == "https://oauth2.googleapis.com/token", "token endpoint")
        expect(String(decoding: token.httpBody!, as: UTF8.self).contains("code=a%26b%2Bc"), "form encoding")
        let list = YouTubeAPI.listRequest(.videos("PL1", "Example"), page: "next", accessToken: "mock")
        expect(fields(list.url!)["pageToken"] == "next" && fields(list.url!)["playlistId"] == "PL1" && fields(list.url!)["mine"] == nil, "playlist pagination")
        expect(list.url?.query?.contains("mock") == false, "token stays out of URL")
        for (body, expected) in [("accessNotConfigured", AccountError.apiDisabled), ("quotaExceeded", .quota), ("forbidden", .access)] {
            do {
                _ = try YouTubeAPI.decode(Data(body.utf8), status: 403, list: .playlists)
                fatalError("unexpected success")
            } catch { expect(error as? AccountError == expected, "API failure") }
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockGoogle.self]
        let api = YouTubeAPI(session: URLSession(configuration: config))
        var vault: GoogleCredential?
        let account = YouTubeAccount(api: api, load: { vault }, persist: { vault = $0 })
        expect(!account.configured && !account.connected, "unconfigured")
        account.signIn { _ in fatalError("Unconfigured login opened the browser") }
        expect(account.phase == .idle, "wait for desktop client")
        account.configure(with: Data(#"{"web":{"client_id":"123.apps.googleusercontent.com"}}"#.utf8))
        expect(account.error == .invalidClient && vault == nil, "explain unsupported client")
        account.configure(with: data)
        expect(account.configured && !account.connected && account.error == nil && vault?.client == client, "ready to authorize")
        account.configure(with: Data("{}".utf8))
        expect(account.error == .invalidClient && vault?.client == client, "bad import preserves previous client")
        account.configure(with: data)
        let locked = YouTubeAccount(api: api, load: { nil }, persist: { _ in throw AccountError.storage })
        locked.configure(with: data)
        expect(locked.error == .storage && !locked.configured, "no unsaved configuration")
        if CommandLine.arguments.contains("--loopback") {
            try await checkCallback(account)
            expect(vault?.refreshToken == "mock-refresh", "exchange saved refresh token")
        }

        vault = GoogleCredential(client: client, refreshToken: "existing")
        let restored = YouTubeAccount(api: api, load: { vault }, persist: { vault = $0 })
        let initialCount = MockGoogle.grants
        await restored.loadProfile()
        expect(restored.profile?.title == "My Channel" && restored.connected, "restore channel")
        restored.signIn { _ in fatalError("Signed-in account reopened the browser") }
        expect(restored.phase == .idle && restored.connected, "signed-in login button opens account only")
        let subs = try await restored.fetch(.subscriptions)
        expect(subs.items.first?.title == "Subscription" && subs.next == "more", "subscription channel")
        let lists = try await restored.fetch(.playlists)
        expect(lists.items.first?.destination == .playlist("PL1") && lists.items.first?.subtitle == "2 个视频", "playlist")
        let items = try await restored.fetch(.videos("PL1", "Example"))
        expect(items.items[0].destination == .video(URL(string: "https://www.youtube.com/watch?v=aqz-KE-bpKQ")!), "video target")
        expect(items.items[1].destination == .unavailable, "missing video")
        expect(MockGoogle.grants == initialCount + 1 && vault?.refreshToken == "mock-refresh", "reuse and rotate token")
        MockGoogle.rejectOnce = true
        _ = try await restored.fetch(.playlists)
        expect(MockGoogle.grants == initialCount + 2, "renew after 401")
        MockGoogle.rejectOnce = true
        MockGoogle.revoked = true
        await restored.loadProfile()
        expect(!restored.connected && restored.profile == nil && restored.error == .expired, "revocation clears identity")
        expect(restored.configured && vault?.refreshToken == nil, "client remains")
        restored.signOut(removeClient: true)
        expect(vault == nil && !restored.configured, "forget client")
    }

    @MainActor private static func checkCallback(_ account: YouTubeAccount) async throws {
        var url: URL?
        func begin() async throws -> (URL, String) {
            url = nil
            account.signIn { url = $0; return true }
            for _ in 0..<100 where url == nil && account.phase == .browser { try await Task.sleep(for: .milliseconds(30)) }
            guard let url else { throw account.error ?? AccountError.callback }
            let params = fields(url)
            return (URL(string: params["redirect_uri"]!)!, params["state"]!)
        }

        _ = try await begin()
        account.cancelSignIn()
        expect(account.phase == .idle && !account.connected, "cancel login")
        let (deny, state) = try await begin()
        let session = URLSession(configuration: .ephemeral)
        let (_, bad) = try await session.data(from: deny.appending(queryItems: [.init(name: "state", value: "bad"), .init(name: "code", value: "x")]))
        expect((bad as? HTTPURLResponse)?.statusCode == 400 && account.phase == .browser, "invalid callback keeps listener")
        _ = try await session.data(from: deny.appending(queryItems: [.init(name: "state", value: state), .init(name: "error", value: "access_denied")]))
        expect(account.error == .declined && !account.connected, "actual denial callback")
        let (grant, challenge) = try await begin()
        let (body, ok) = try await session.data(from: grant.appending(queryItems: [.init(name: "state", value: challenge), .init(name: "code", value: "fictitious")]))
        expect((ok as? HTTPURLResponse)?.statusCode == 200 && !String(decoding: body, as: UTF8.self).contains("fictitious"), "safe browser page")
        for _ in 0..<100 where account.phase != .idle { try await Task.sleep(for: .milliseconds(30)) }
        expect(account.connected && account.phase == .idle, "login returns to account")
        await account.loadProfile()
        expect(account.profile?.title == "My Channel", "profile available after browser callback")
    }
}
