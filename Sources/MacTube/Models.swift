import Foundation

struct Video: Identifiable, Hashable, Codable {
    let id: String
    var title: String
    var author: String
    var channel: String?
    var published: Date?
    var topic: String?
    var duration: String?

    var url: URL { YouTube.watch(id) }
    var thumbnail: URL { URL(string: "https://i.ytimg.com/vi/\(id)/hqdefault.jpg")! }
    var artwork: String? { Catalog.covers[id] }

    func matches(_ term: String) -> Bool {
        [title, author, topic ?? "", id, Catalog.headlines[id] ?? ""].joined(separator: " ")
            .localizedStandardContains(term)
    }
}

struct Channel: Identifiable, Hashable, Codable {
    let id: String
    var title: String

    var hasFeed: Bool { YouTube.isChannelID(id) }
    var url: URL {
        let root = URL(string: "https://www.youtube.com")!
        return hasFeed ? root.appendingPathComponent("channel").appendingPathComponent(id)
            : root.appendingPathComponent(id)
    }
}

// All IDs are validated before entering the player. Only the canonical URL goes to oEmbed.
struct VideoLink: Hashable {
    let id: String
    var start: Int?
}

enum YouTube {
    static let home = URL(string: "https://www.youtube.com/")!
    static let allowedHosts: Set<String> = [
        "youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com",
        "youtu.be", "www.youtu.be", "www.youtube-nocookie.com", "youtube-nocookie.com"
    ]

    static func url(_ input: String) -> URL? {
        let s = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.contains(where: { $0.isWhitespace }) else { return nil }
        let value = s.contains("://") ? s : "https://" + s
        guard let u = URL(string: value), let host = u.host?.lowercased(), allowedHosts.contains(host),
              ["https", "http"].contains(u.scheme?.lowercased()), u.user == nil, u.password == nil, u.port == nil else { return nil }
        return u
    }

    static func isVideoID(_ s: String) -> Bool {
        s.utf8.count == 11 && s.range(of: #"^[a-zA-Z0-9_-]{11}$"#, options: .regularExpression) != nil
    }

    static func isChannelID(_ s: String) -> Bool {
        s.utf8.count == 24 && s.range(of: #"^UC[a-zA-Z0-9_-]{22}$"#, options: .regularExpression) != nil
    }

    static func link(_ input: String) -> VideoLink? {
        guard let url = url(input), let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        func query(_ name: String) -> String? { parts.queryItems?.first { $0.name == name }?.value }
        let path = url.pathComponents.dropFirst()
        let id: String?
        if ["youtu.be", "www.youtu.be"].contains(parts.host?.lowercased()) {
            id = path.first
        } else if path.first == "watch" {
            id = query("v")
        } else if let kind = path.first, ["shorts", "embed", "live", "v"].contains(kind) {
            id = path.dropFirst().first
        } else {
            return nil
        }
        guard let id, isVideoID(id) else { return nil }
        let stamp = query("t") ?? query("start") ?? query("time_continue") ?? parts.fragment?.replacingOccurrences(of: "t=", with: "")
        return VideoLink(id: id, start: stamp.flatMap(parseTime))
    }

    static func parseTime(_ s: String) -> Int? {
        if let value = Int(s), (0...604800).contains(value) { return value }
        guard s.count <= 18, !s.isEmpty, s.range(of: #"^(?:[0-9]{1,4}h)?(?:[0-9]{1,5}m)?(?:[0-9]{1,6}s)?$"#, options: .regularExpression) != nil else { return nil }
        var n = 0, sum = 0
        for c in s {
            if let digit = c.wholeNumberValue { n = n * 10 + digit }
            else { sum += n * (c == "h" ? 3600 : c == "m" ? 60 : 1); n = 0 }
        }
        return sum <= 604800 ? sum : nil
    }

    static func channelID(_ text: String) -> String? {
        let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var id = s
        if let u = url(s), !["youtu.be", "www.youtu.be"].contains(u.host?.lowercased()) {
            let path = u.pathComponents.dropFirst()
            if path.first == "channel" { id = path.dropFirst().first ?? "" }
            else { id = path.first ?? "" }
        }
        if isChannelID(id) { return id }
        guard id.hasPrefix("@"), (2...80).contains(id.count),
              id.dropFirst().allSatisfy({ $0.isLetter || $0.isNumber || "-._·".contains($0) }) else { return nil }
        return id
    }

    static func watch(_ id: String, at seconds: Int = 0) -> URL {
        var items = [URLQueryItem(name: "v", value: id)]
        if seconds > 0 { items.append(.init(name: "t", value: "\(seconds)s")) }
        return home.appendingPathComponent("watch").appending(queryItems: items)
    }

    static func search(_ term: String) -> URL {
        let url = home.appendingPathComponent("results").appending(queryItems: [.init(name: "search_query", value: term)])
        return URL(string: url.absoluteString.replacingOccurrences(of: "+", with: "%2B")) ?? url
    }
}

enum Catalog {
    static let channels: [Channel] = [
        .init(id: "UCmheCYT4HlbFi943lpH009Q", title: "NASA Johnson"),
        .init(id: "UCBJycsmduvYEL83R_U4JriQ", title: "Marques Brownlee"),
        .init(id: "UCYO_jab_esuFRV4b17AJtAw", title: "3Blue1Brown"),
        .init(id: "UCsXVk37bltHxD1rDPwtNM8Q", title: "Kurzgesagt"),
        .init(id: "UCPKT_csvP72boVX0XrMtagQ", title: "Cercle")
    ]
    static let videos: [Video] = [
        .init(id: "yQNEKTOL_oA", title: "Earth from Space in 4K – Expedition 65 Edition", author: "NASA Johnson", channel: channels[0].id, topic: "自然"),
        .init(id: "86Gy035z_KA", title: "Apple Vision Pro Review: Tomorrow’s Ideas… Today’s Tech!", author: "Marques Brownlee", channel: channels[1].id, topic: "科技"),
        .init(id: "jfKfPfyJRdk", title: "lofi hip hop radio 📚 beats to relax/study to", author: "Lofi Girl", channel: "@LofiGirl", topic: "音乐", duration: "直播"),
        .init(id: "WhWc3b3KhnY", title: "Spring – Blender Open Movie", author: "Blender Studio", channel: "@BlenderStudio", topic: "动画"),
        .init(id: "aircAruvnKk", title: "But what is a neural network? | Deep learning chapter 1", author: "3Blue1Brown", channel: channels[2].id, topic: "科技"),
        .init(id: "cTQ3Ko9ZKg8", title: "Our Planet | Frozen Worlds | Full Episode", author: "Netflix", channel: "@Netflix", topic: "自然"),
        .init(id: "sCNlt5nvSI8", title: "FKJ live at Salar de Uyuni in Bolivia for Cercle", author: "Cercle", channel: channels[4].id, topic: "音乐"),
        .init(id: "uD4izuDMUQA", title: "Timelapse of the Future: A Journey to the End of Time (4K)", author: "melodysheep", channel: "@melodysheep", topic: "自然"),
        .init(id: "h6fcK_fRYaI", title: "The Egg – A Short Story", author: "Kurzgesagt", channel: channels[3].id, topic: "动画"),
        .init(id: "QZwneRb-zqA", title: "Exploring How Computers Work", author: "Sebastian Lague", channel: "@SebastianLague", topic: "科技"),
        .init(id: "fyOVKyaKJq4", title: "Switzerland 4K – Scenic Relaxation Film With Inspiring Music", author: "Scenic Relaxation", channel: "@ScenicRelaxationFilms", topic: "自然"),
        .init(id: "rMWjbb2l5BE", title: "Daniel Caesar: Tiny Desk Concert", author: "NPR Music", channel: "@nprmusic", topic: "音乐"),
        .init(id: "aqz-KE-bpKQ", title: "Big Buck Bunny 60fps 4K – Official Blender Foundation Short Film", author: "Blender", channel: "@BlenderOfficial", topic: "动画")
    ]
    static let covers = Dictionary(uniqueKeysWithValues: zip(videos.map(\.id), ["earth","vision","lofi","spring","neural","ice","uyuni","future","egg","chip","alps","tiny","bunny"]))
    static let features = [videos[0], videos[6], videos[3], videos[1]]
    static let headlines = ["yQNEKTOL_oA": "从太空看地球", "sCNlt5nvSI8": "天空之镜，落日现场", "WhWc3b3KhnY": "春日森林奇遇", "86Gy035z_KA": "初探 Apple Vision Pro"]
}

struct Watched: Codable, Equatable {
    var video: Video
    var seconds: Int
    var duration: Int
    var updated: Date
    var resume: Int {
        guard seconds >= 5, duration > 0, duration - seconds > 10 else { return 0 }
        return seconds
    }
}

struct CollectionState: Codable {
    var later: [Video] = []
    var favorites: [Video] = []
    var history: [Watched] = []
    var channels: [Channel] = Catalog.channels
    var trackHistory = true
    var resumePlayback = true
    var appearance = "system"
    var listMode = false
    var searches: [String] = []

    mutating func toggle(_ video: Video, in key: WritableKeyPath<Self, [Video]>) {
        if self[keyPath: key].contains(where: { $0.id == video.id }) {
            self[keyPath: key].removeAll { $0.id == video.id }
        } else {
            self[keyPath: key].insert(video, at: 0)
        }
    }

    mutating func record(_ video: Video, seconds: Int, duration: Int) {
        guard trackHistory else { return }
        history.removeAll { $0.video.id == video.id }
        history.insert(Watched(video: video, seconds: max(0, seconds), duration: max(0, duration), updated: Date()), at: 0)
        if history.count > 250 { history.removeLast(history.count - 250) }
    }

    mutating func enrich(_ video: Video) {
        for i in later.indices where later[i].id == video.id { later[i] = video }
        for i in favorites.indices where favorites[i].id == video.id { favorites[i] = video }
        for i in history.indices where history[i].video.id == video.id { history[i].video = video }
    }

    func save(to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
    static func load(from url: URL) throws -> Self {
        guard FileManager.default.fileExists(atPath: url.path) else { return .init() }
        return try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}
