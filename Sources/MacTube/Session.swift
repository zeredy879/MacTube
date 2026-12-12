import SwiftUI
import AppKit

enum Route: Hashable {
    case home, updates, later, favorites, history
    case channel(Channel), watch(Video, Int), search(String), web(URL)
    var title: String {
        switch self {
        case .home: "探索"
        case .updates: "频道动态"
        case .later: "稍后观看"
        case .favorites: "我的收藏"
        case .history: "观看记录"
        case .channel(let channel): channel.title
        case .watch(let video, _): video.title
        case .search(let query): query
        case .web: "YouTube"
        }
    }
    var library: Bool { self == .later || self == .favorites || self == .history }
}

enum Dialog: String, Identifiable {
    case settings, channel
    var id: String { rawValue }
}

@MainActor
final class Session: ObservableObject {
    @Published var collection: CollectionState {
        didSet {
            guard writable else { return }
            do { try collection.save(to: file) }
            catch { notify("无法保存本机资料库，请检查磁盘空间和写入权限") }
        }
    }
    @Published private(set) var route: Route = .home
    @Published var sidebar = true
    @Published var query = ""
    @Published var focusRequest = 0
    @Published var dialog: Dialog?
    @Published var message: String?
    @Published var featuredIndex = 0
    @Published var topic = "全部"
    @Published var apiEnabled: Bool
    @Published var newWebURL: URL?
    @Published var playerCommand = 0
    private var previous: [Route] = []
    private var forward: [Route] = []
    private var notification: Task<Void, Never>?
    private let file: URL
    private var writable = true
    var useHistory: Bool { collection.trackHistory && collection.resumePlayback }
    var canBack: Bool { !previous.isEmpty }
    var canForward: Bool { !forward.isEmpty }
    var isWatching: Bool { if case .watch = route { return true }; return false }
    var appearance: ColorScheme? {
        switch collection.appearance { case "light": .light; case "dark": .dark; default: nil }
    }

    init(file: URL? = nil) {
        let url = file ?? URL.applicationSupportDirectory.appendingPathComponent("MacTube/library.json")
        self.file = url
        apiEnabled = UserDefaults.standard.bool(forKey: "nativeSearch")
        do { collection = try CollectionState.load(from: url) }
        catch {
            collection = .init()
            writable = false
            message = "资料库文件无法读取，为保护原文件，本次更改不会保存。"
        }
    }

    func notify(_ text: String) {
        notification?.cancel()
        message = text
        notification = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { self?.message = nil }
        }
    }

    private func show(_ page: Route) {
        NSApp?.keyWindow?.makeFirstResponder(nil)
        newWebURL = nil
        query = ""
        if case .search(let text) = page { query = text }
        route = page
    }

    func go(_ page: Route) {
        guard page != route else {
            if page == .home { topic = "全部" }
            NSApp?.keyWindow?.makeFirstResponder(nil)
            return
        }
        previous.append(route)
        if previous.count > 80 { previous.removeFirst() }
        forward.removeAll()
        show(page)
    }

    func back() {
        guard let last = previous.popLast() else { return }
        forward.append(route)
        show(last)
    }
    func next() {
        guard let last = forward.popLast() else { return }
        previous.append(route)
        show(last)
    }

    var library: [Video] {
        var seen = Set<String>()
        return (collection.favorites + collection.later + collection.history.map(\.video) + Catalog.videos)
            .filter { seen.insert($0.id).inserted }
    }
    func search(_ input: String) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if let link = YouTube.link(text) {
            play(link)
        } else if let channel = YouTube.channelID(text) {
            openChannel(channel, title: channel)
        } else if let url = YouTube.url(text) {
            go(.web(url))
        } else if text.contains("://") {
            notify("请粘贴 YouTube 视频链接或输入搜索词")
        } else {
            if collection.trackHistory {
                collection.searches = Array(([text] + collection.searches.filter { $0 != text }).prefix(8))
            }
            go(.search(text))
        }
    }

    func paste() {
        guard let text = NSPasteboard.general.string(forType: .string), YouTube.url(text) != nil else {
            notify("剪贴板中没有可打开的 YouTube 链接")
            return
        }
        search(text)
    }

    func play(_ link: VideoLink) {
        let item = library.first { $0.id == link.id } ?? Video(id: link.id, title: "YouTube 视频", author: "YouTube")
        play(item, start: link.start)
    }

    func play(_ video: Video, start: Int? = nil) {
        guard YouTube.isVideoID(video.id) else { notify("视频链接无效"); return }
        let saved = collection.history.first { $0.video.id == video.id }?.resume ?? 0
        go(.watch(video, start ?? (useHistory ? saved : 0)))
    }

    func openChannel(_ id: String, title: String) {
        guard YouTube.channelID(id) != nil else { return }
        let channel = collection.channels.first { $0.id == id } ?? Channel(id: id, title: title)
        if channel.hasFeed { go(.channel(channel)) }
        else { go(.web(channel.url)) }
    }

    func pin(_ channel: Channel) {
        if collection.channels.contains(where: { $0.id == channel.id }) {
            collection.channels.removeAll { $0.id == channel.id }
            notify("已从侧栏移除频道")
        } else {
            collection.channels.insert(channel, at: 0)
            notify("已固定到侧栏")
        }
    }
    func later(_ video: Video) -> Bool { collection.later.contains { $0.id == video.id } }
    func favorite(_ video: Video) -> Bool { collection.favorites.contains { $0.id == video.id } }
    func toggleLater(_ video: Video) {
        collection.toggle(video, in: \.later)
        notify(later(video) ? "已加入稍后观看" : "已从稍后观看移除")
    }
    func toggleFavorite(_ video: Video) {
        collection.toggle(video, in: \.favorites)
        notify(favorite(video) ? "已加入我的收藏" : "已取消收藏")
    }
    func copy(_ url: URL) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString, forType: .string)
        notify("已复制链接")
    }

    func saveKey(_ key: String) -> Bool {
        guard SearchKey.store(key) else { return false }
        apiEnabled = !key.isEmpty
        UserDefaults.standard.set(apiEnabled, forKey: "nativeSearch")
        notify(apiEnabled ? "已启用原生搜索" : "已切换到 YouTube 网页搜索")
        return true
    }
}
