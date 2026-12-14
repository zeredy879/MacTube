import AppKit
import CryptoKit
import Network
import Security

enum AccountError: LocalizedError, Equatable {
    case invalidClient, storage, browser, callback, timeout, declined, authorization, expired, network
    case apiDisabled, quota, access, missingChannel, invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidClient: "请从 Google Cloud 下载“桌面应用”类型的 OAuth 客户端 JSON 文件。"
        case .storage: "无法访问钥匙串。请检查 MacTube 的访问权限后重试。"
        case .browser: "无法打开默认浏览器，请检查系统的默认浏览器设置。"
        case .callback: "无法接收浏览器的授权回复，请重新登录。"
        case .timeout: "登录已超时，请重新登录。"
        case .declined: "未获得 YouTube 读取权限。请确认你已允许访问，且账号在项目的测试用户中。"
        case .authorization: "Google 未能完成授权，请检查 OAuth 客户端配置并重新登录。"
        case .expired: "Google 授权已失效，请重新登录。"
        case .network: "暂时无法连接到 Google，请检查网络后重试。"
        case .apiDisabled: "请为此 OAuth 客户端所在的项目启用 YouTube Data API v3，稍后再试。"
        case .quota: "该项目的 YouTube 请求配额已用完，请稍后重试。"
        case .access: "当前账号没有权限查看这些内容。"
        case .missingChannel: "此账号没有可用的 YouTube 频道。"
        case .invalidResponse: "无法读取 Google 返回的数据，请稍后重试。"
        }
    }
}

struct DesktopClient: Codable, Equatable {
    let client_id: String
    let client_secret: String?

    // Only accept the JSON fields needed for an installed application. The
    // file never controls the request hosts, OAuth scope or callback URL.
    static func parse(_ data: Data) throws -> Self {
        struct Export: Decodable { let installed: DesktopClient }
        guard data.count <= 128 * 1024,
              let client = try? JSONDecoder().decode(Export.self, from: data).installed,
              client.client_id.range(of: #"^[A-Za-z0-9_-]+\.apps\.googleusercontent\.com$"#, options: .regularExpression) != nil,
              client.client_id.count <= 256, (client.client_secret?.count ?? 0) <= 1024
        else { throw AccountError.invalidClient }
        return client
    }
}

// Store the configuration and its refresh token atomically. An access token
// never needs to leave memory or be exposed to the website.
struct GoogleCredential: Codable {
    let client: DesktopClient
    var refreshToken: String?

    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "app.mactube.desktop.oauth",
         kSecAttrAccount as String: "youtube.readonly"]
    }

    static func load() throws -> Self? {
        var query = Self.query
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data,
              let saved = try? JSONDecoder().decode(Self.self, from: data)
        else { throw AccountError.storage }
        return saved
    }

    static func store(_ credential: Self?) throws {
        guard let credential else {
            let status = SecItemDelete(query as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else { throw AccountError.storage }
            return
        }
        let update = [kSecValueData as String: try JSONEncoder().encode(credential)]
        var status = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = update[kSecValueData as String]
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw AccountError.storage }
    }
}

struct OAuthRequest {
    static let scope = "https://www.googleapis.com/auth/youtube.readonly"
    let client: DesktopClient
    let state: String
    let verifier: String
    let port: UInt16
    var redirect: String { "http://127.0.0.1:\(port)/" }

    init(client: DesktopClient, port: UInt16) {
        self.client = client
        self.port = port
        self.state = Self.random()
        self.verifier = Self.random()
    }

    private static func random() -> String {
        var generator = SystemRandomNumberGenerator()
        return urlBase64(Data((0..<32).map { _ in UInt8.random(in: 0...255, using: &generator) }))
    }

    private static func urlBase64(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    static func challenge(for verifier: String) -> String {
        urlBase64(Data(SHA256.hash(data: Data(verifier.utf8))))
    }

    var url: URL {
        URL(string: "https://accounts.google.com/o/oauth2/v2/auth")!.appending(queryItems: [
            .init(name: "client_id", value: client.client_id),
            .init(name: "redirect_uri", value: redirect),
            .init(name: "response_type", value: "code"),
            .init(name: "scope", value: Self.scope),
            .init(name: "access_type", value: "offline"),
            .init(name: "prompt", value: "select_account consent"),
            .init(name: "code_challenge", value: Self.challenge(for: verifier)),
            .init(name: "code_challenge_method", value: "S256"),
            .init(name: "state", value: state)
        ])
    }

    // Ignore unrelated local requests (including favicon requests), so a
    // wrong state or a stale callback cannot complete or cancel this attempt.
    func callback(_ header: String) -> Result<String, AccountError>? {
        let lines = header.components(separatedBy: "\r\n")
        let request = lines[0].split(separator: " ")
        let hosts = lines.dropFirst().filter { $0.lowercased().hasPrefix("host:") }
        guard request.count == 3, request[0] == "GET", request[1].hasPrefix("/?"),
              request[2].hasPrefix("HTTP/1."), hosts.count == 1,
              hosts[0].dropFirst(5).trimmingCharacters(in: .whitespaces) == "127.0.0.1:\(port)",
              let items = URLComponents(string: String(request[1]))?.queryItems else { return nil }
        let states = items.filter { $0.name == "state" }
        guard states.count == 1, states[0].value == state else { return nil }
        let codes = items.filter { $0.name == "code" }
        let errors = items.filter { $0.name == "error" }
        if codes.isEmpty, errors.count == 1 {
            return .failure(errors[0].value == "access_denied" ? .declined : .authorization)
        }
        guard errors.isEmpty, codes.count == 1, let code = codes[0].value, !code.isEmpty else { return nil }
        return .success(code)
    }
}

/// One listener per authorization attempt, reachable only over IPv4 loopback.
@MainActor
final class BrowserAuthorization {
    typealias Completion = (Result<(OAuthRequest, String), AccountError>) -> Void
    private var listener: NWListener?
    private var connections = [ObjectIdentifier: NWConnection]()
    private var expiry: Task<Void, Never>?
    private var completion: Completion?
    private var request: OAuthRequest?

    func start(client: DesktopClient, open: @escaping (URL) -> Bool,
               completion: @escaping Completion) {
        cancel()
        self.completion = completion
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        do {
            let server = try NWListener(using: parameters)
            listener = server
            server.stateUpdateHandler = { [weak self, weak server] state in
                MainActor.assumeIsolated {
                    guard let self, let server, self.listener === server else { return }
                    switch state {
                    case .ready:
                        guard self.request == nil else { return }
                        guard let port = server.port else { self.finish(.failure(.callback)); return }
                        let request = OAuthRequest(client: client, port: port.rawValue)
                        self.request = request
                        if !open(request.url) { self.finish(.failure(.browser)) }
                    case .failed: self.finish(.failure(.callback))
                    default: break
                    }
                }
            }
            server.newConnectionHandler = { [weak self, weak server] connection in
                MainActor.assumeIsolated {
                    guard let self, let server, self.listener === server, self.connections.count < 8 else {
                        connection.cancel()
                        return
                    }
                    let key = ObjectIdentifier(connection)
                    self.connections[key] = connection
                    connection.start(queue: .main)
                    self.read(connection, Data())
                    DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self, weak connection] in
                        guard let connection, self?.connections[key] === connection else { return }
                        self?.connections.removeValue(forKey: key)?.cancel()
                    }
                }
            }
            server.start(queue: .main)
            expiry = Task { [weak self] in
                try? await Task.sleep(for: .seconds(300))
                if !Task.isCancelled { self?.finish(.failure(.timeout)) }
            }
        } catch { finish(.failure(.callback)) }
    }

    private func read(_ connection: NWConnection, _ buffer: Data) {
        let key = ObjectIdentifier(connection)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, done, error in
            MainActor.assumeIsolated {
                guard let self, self.connections[key] != nil else { return }
                var received = buffer
                if let data { received.append(data) }
                if let end = received.range(of: Data("\r\n\r\n".utf8)), end.lowerBound <= 16384 {
                    let header = String(decoding: received[..<end.lowerBound], as: UTF8.self)
                    self.connections.removeValue(forKey: key)
                    guard let request = self.request, let result = request.callback(header) else {
                        self.reply(connection, status: "400 Bad Request", text: "此链接无效或已过期。请从 MacTube 重新发起登录。")
                        return
                    }
                    self.reply(connection, status: "200 OK", text: "已收到 Google 的回复。请返回 MacTube 查看结果，现在可以关闭此标签页。")
                    self.finish(result.map { (request, $0) })
                } else if done || error != nil || received.count > 16384 {
                    self.connections.removeValue(forKey: key)?.cancel()
                } else {
                    self.read(connection, received)
                }
            }
        }
    }

    private func reply(_ connection: NWConnection, status: String, text: String) {
        let body = "<!doctype html><html lang='zh-CN'><meta charset='utf-8'><title>MacTube</title><main><h1>MacTube</h1><p>\(text)</p></main></html>"
        let lines = ["HTTP/1.1 \(status)", "Content-Type: text/html; charset=utf-8",
                     "Cache-Control: no-store", "Referrer-Policy: no-referrer",
                     "Content-Security-Policy: default-src 'none'; frame-ancestors 'none'",
                     "Content-Length: \(body.utf8.count)", "Connection: close", "", body]
        connection.send(content: Data(lines.joined(separator: "\r\n").utf8),
                        completion: .contentProcessed { _ in connection.cancel() })
    }

    private func finish(_ result: Result<(OAuthRequest, String), AccountError>) {
        let callback = completion
        cancel()
        callback?(result)
    }

    func cancel() {
        expiry?.cancel()
        expiry = nil
        listener?.cancel()
        listener = nil
        connections.values.forEach { $0.cancel() }
        connections.removeAll()
        completion = nil
        request = nil
    }
}
