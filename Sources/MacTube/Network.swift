import Foundation
import Security

struct SearchPage {
    let videos: [Video]
    let next: String?
}

enum NetworkIssue: LocalizedError {
    case invalidResponse, unavailable(Int)
    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "暂时无法读取 YouTube 返回的内容。"
        case .unavailable(let status): return "YouTube 请求失败（HTTP \(status)）。"
        }
    }
}

enum VideoService {
    static func request(_ url: URL, key: String? = nil) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: 16)
        if let key { request.setValue(key, forHTTPHeaderField: "X-Goog-Api-Key") }
        request.setValue("zh-CN,zh;q=0.9,en;q=0.8", forHTTPHeaderField: "Accept-Language")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw NetworkIssue.invalidResponse }
        guard (200...299).contains(http.statusCode) else { throw NetworkIssue.unavailable(http.statusCode) }
        try Task.checkCancellation()
        return data
    }

    static func details(for id: String) async throws -> Video {
        struct Metadata: Decodable { let title: String, author_name: String, author_url: String? }
        let target = YouTube.home.appendingPathComponent("oembed").appending(queryItems: [
            .init(name: "url", value: YouTube.watch(id).absoluteString), .init(name: "format", value: "json")])
        let data = try await request(target)
        let metadata = try JSONDecoder().decode(Metadata.self, from: data)
        return Video(id: id, title: metadata.title, author: metadata.author_name, channel: metadata.author_url.flatMap(YouTube.channelID))
    }

    static func feed(for channel: Channel) async throws -> [Video] {
        guard channel.hasFeed else { return [] }
        let url = YouTube.home.appendingPathComponent("feeds/videos.xml").appending(queryItems: [.init(name: "channel_id", value: channel.id)])
        let data = try await request(url)
        return try ChannelFeed().read(data, channel: channel)
    }

    static func search(_ query: String, token: String?, apiKey: String) async throws -> SearchPage {
        var items = ["part": "snippet", "type": "video", "maxResults": "24",
                     "q": query, "relevanceLanguage": "zh", "videoEmbeddable": "true"]
        if let token { items["pageToken"] = token }
        let url = URL(string: "https://www.googleapis.com/youtube/v3/search")!
            .appending(queryItems: items.map { URLQueryItem(name: $0.key, value: $0.value) })
        let escaped = URL(string: url.absoluteString.replacingOccurrences(of: "+", with: "%2B")) ?? url
        return try decodeSearch(await request(escaped, key: apiKey))
    }

    static func decodeSearch(_ data: Data) throws -> SearchPage {
        struct Result: Decodable {
            struct Item: Decodable {
                struct ID: Decodable { var videoId: String? }
                struct Snippet: Decodable {
                    var title: String, channelTitle: String, publishedAt: String, channelId: String
                    var liveBroadcastContent: String?
                }
                var id: ID, snippet: Snippet?
            }
            var items: [Item], nextPageToken: String?
        }
        let result = try JSONDecoder().decode(Result.self, from: data)
        let formatter = ISO8601DateFormatter()
        var seen = Set<String>()
        let videos: [Video] = result.items.compactMap { item in
            guard let id = item.id.videoId, let s = item.snippet, YouTube.isVideoID(id),
                  seen.insert(id).inserted else { return nil }
            let title = s.title.replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&#39;", with: "'").replacingOccurrences(of: "&lt;", with: "<")
                .replacingOccurrences(of: "&gt;", with: ">").replacingOccurrences(of: "&amp;", with: "&")
            return Video(id: id, title: title, author: s.channelTitle, channel: YouTube.channelID(s.channelId),
                         published: formatter.date(from: s.publishedAt), duration: s.liveBroadcastContent == "live" ? "直播" : nil)
        }
        return .init(videos: videos, next: result.nextPageToken)
    }
}

final class ChannelFeed: NSObject, XMLParserDelegate {
    private var channel: Channel!
    private var current: [String: String]?
    private var buffer = ""
    private var videos: [Video] = []
    private let formatter = ISO8601DateFormatter()
    private var sawFeed = false

    func read(_ data: Data, channel: Channel) throws -> [Video] {
        self.channel = channel
        let parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = self
        guard parser.parse(), sawFeed else { throw NetworkIssue.invalidResponse }
        return videos
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String]) {
        buffer = ""
        if name == "feed" { sawFeed = true }
        if name == "entry" { current = [:] }
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) { buffer += string }
    func parser(_ parser: XMLParser, foundCDATA data: Data) { buffer += String(decoding: data, as: UTF8.self) }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        if ["yt:videoId", "title", "name", "published"].contains(name) {
            current?[name] = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if name == "entry" {
            defer { current = nil }
            guard let entry = current, let id = entry["yt:videoId"], YouTube.isVideoID(id),
                  let title = entry["title"], !videos.contains(where: { $0.id == id }) else { return }
            videos.append(.init(id: id, title: title, author: entry["name"] ?? channel.title,
                                channel: channel.id, published: entry["published"].flatMap(formatter.date)))
        }
    }
}

// No credentials are bundled. Keychain access only occurs after the user opts in.
enum SearchKey {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "app.mactube.desktop.youtube", kSecAttrAccount as String: "data-api"]
    }
    static func read() -> String? {
        var options = query
        options[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(options as CFDictionary, &value) == errSecSuccess,
              let data = value as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    static func store(_ key: String) -> Bool {
        if key.isEmpty {
            let code = SecItemDelete(query as CFDictionary)
            return code == errSecSuccess || code == errSecItemNotFound
        }
        let update = [kSecValueData as String: Data(key.utf8)]
        let code = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if code == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = Data(key.utf8)
            return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
        }
        return code == errSecSuccess
    }
}
