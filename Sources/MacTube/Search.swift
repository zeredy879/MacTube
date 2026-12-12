import SwiftUI
import WebKit

struct SearchPageView: View {
    @EnvironmentObject private var session: Session
    let term: String
    @State private var local = false
    @State private var page: SearchPage?
    @State private var error: String?
    @State private var loading = false
    @State private var token: String?
    @State private var web = false
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("搜索结果").font(.title2.bold())
                Spacer()
                Picker("搜索范围", selection: $local) {
                    Text("YouTube").tag(false)
                    Text("本机与精选").tag(true)
                }.labelsHidden().pickerStyle(.segmented).frame(width: 198)
            }.padding(.horizontal, 27).padding(.vertical, 11)
            if local {
                let matches = session.library.filter { $0.matches(term) }
                if matches.isEmpty {
                    EmptyPage(icon: "magnifyingglass", title: "本机没有匹配的视频", subtitle: "还可以在 YouTube 上搜索「\(term)」。") {
                        Button("搜索 YouTube") { local = false }
                    }
                } else {
                    ScrollView { Gallery(videos: matches).padding(27) }
                }
            } else if web || !session.apiEnabled {
                WebPage(url: YouTube.search(term), openVideos: true)
            } else {
                nativeResults.task(id: token) { await fetch() }
            }
        }
    }

    @ViewBuilder private var nativeResults: some View {
        if let error {
            EmptyPage(icon: "exclamationmark.circle", title: "无法完成原生搜索", subtitle: error) {
                Button("使用 YouTube 网页搜索") { web = true }
                Button("设置") { session.dialog = .settings }
            }
        } else if let page, page.videos.isEmpty {
            EmptyPage(icon: "magnifyingglass", title: "未找到视频", subtitle: "尝试换一个关键词。") {
                Button("查看网页结果") { web = true }
            }
        } else {
            ScrollView {
                Gallery(videos: page?.videos ?? []).padding(26)
                if loading { ProgressView().controlSize(.small).padding() }
                else if let next = page?.next {
                    Button("加载更多") { token = next }.padding(.bottom, 22)
                }
            }
        }
    }

    private func fetch() async {
        guard token == nil ? page == nil : page?.next == token else { return }
        loading = true
        defer { loading = false }
        guard let key = SearchKey.read() else { error = "读取钥匙串失败，请重新保存 API Key。"; return }
        do {
            let result = try await VideoService.search(term, token: token, apiKey: key)
            guard !Task.isCancelled else { return }
            let old = page?.videos ?? []
            let seen = Set(old.map(\.id))
            page = SearchPage(videos: old + result.videos.filter { !seen.contains($0.id) }, next: result.next)
        } catch {
            if !Task.isCancelled { self.error = error.localizedDescription }
        }
    }
}

@MainActor
final class WebStatus: ObservableObject {
    @Published var failed = false
    @Published var busy = true
    @Published var canBack = false
    @Published var current: URL?
    weak var view: WKWebView?
    func reload(_ url: URL) {
        failed = false; busy = true
        view?.load(URLRequest(url: current ?? url, timeoutInterval: 25))
    }
}

struct WebPage: View {
    @EnvironmentObject private var session: Session
    @StateObject private var status = WebStatus()
    var url: URL
    var openVideos = true
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                IconButton("arrow.uturn.backward", "返回上一网页", size: 13) { status.view?.goBack() }.disabled(!status.canBack)
                IconButton("arrow.clockwise", "重新载入", size: 13) { status.reload(url) }
                if status.busy { ProgressView().controlSize(.mini) }
                Text(status.current?.host ?? "www.youtube.com").font(.system(size: 11)).foregroundStyle(.secondary)
                Spacer()
                if let id = status.current.flatMap({ YouTube.channelID($0.absoluteString) }) {
                    let pinned = session.collection.channels.contains { $0.id == id }
                    SmallAction(title: pinned ? "已固定" : "固定频道", icon: "pin", selected: pinned) {
                        let name = status.view?.title?.replacingOccurrences(of: " - YouTube", with: "") ?? id
                        session.pin(.init(id: id, title: name))
                    }
                }
                if let link = status.current.flatMap({ YouTube.link($0.absoluteString) }) {
                    SmallAction(title: "在播放器打开", icon: "play.rectangle") { session.play(link) }
                }
                IconButton("safari", "在浏览器中打开", size: 14) { NSWorkspace.shared.open(status.current ?? url) }
            }.padding(.horizontal, 21).padding(.vertical, 3)
            Divider()
            ZStack {
                SiteView(url: url, status: status, openVideos: openVideos) { link in session.play(link) }
                if status.failed {
                    EmptyPage(icon: "wifi.exclamationmark", title: "无法连接到 YouTube", subtitle: "请检查网络连接后重试。已保存的收藏和观看记录仍可浏览。") {
                        Button("重新载入") { status.reload(url) }
                        Button("在浏览器中打开") { NSWorkspace.shared.open(status.current ?? url) }
                    }.background(Color.canvas)
                }
            }
        }
    }
}

struct SiteView: NSViewRepresentable {
    var url: URL
    var status: WebStatus
    var openVideos: Bool
    var play: (VideoLink) -> Void

    func makeCoordinator() -> Delegate { Delegate(self) }
    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.preferences.isElementFullscreenEnabled = true
        let web = WKWebView(frame: .zero, configuration: config)
        web.allowsBackForwardNavigationGestures = true
        web.navigationDelegate = context.coordinator
        status.view = web
        context.coordinator.observe(web)
        web.load(URLRequest(url: url, timeoutInterval: 25))
        return web
    }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
    static func dismantleNSView(_ view: WKWebView, coordinator: Delegate) {
        coordinator.observers.removeAll()
        view.navigationDelegate = nil
        view.pauseAllMediaPlayback()
        view.stopLoading()
        view.loadHTMLString("", baseURL: nil)
    }

    @MainActor final class Delegate: NSObject, WKNavigationDelegate {
        let parent: SiteView
        var observers: [NSKeyValueObservation] = []
        private var handedOff = false
        init(_ view: SiteView) { parent = view }
        func observe(_ web: WKWebView) {
            // YouTube also changes the URL with pushState, without an ordinary page load.
            observers = [
                web.observe(\.url, options: [.new]) { [weak self] web, _ in
                    DispatchQueue.main.async { [weak self, weak web] in
                        guard let self, let web, let url = web.url, url.scheme == "https" else { return }
                        self.parent.status.current = url
                        if self.parent.openVideos, let link = YouTube.link(url.absoluteString), !self.handedOff {
                            self.handedOff = true
                            web.pauseAllMediaPlayback()
                            self.parent.play(link)
                        }
                    }
                },
                web.observe(\.canGoBack, options: [.new]) { [weak self] web, _ in
                    DispatchQueue.main.async { [weak self, weak web] in self?.parent.status.canBack = web?.canGoBack ?? false }
                }
            ]
        }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { decisionHandler(.cancel); return }
            if action.targetFrame?.isMainFrame == false { decisionHandler(.allow); return }
            let host = url.host?.lowercased() ?? ""
            let trusted = YouTube.allowedHosts.contains(host) || host == "consent.youtube.com" || host == "consent.google.com"
            if trusted && ["https", "http"].contains(url.scheme), action.targetFrame != nil {
                decisionHandler(.allow)
            } else {
                decisionHandler(.cancel)
                if url.scheme == "https", action.navigationType == .linkActivated || host == "accounts.google.com" {
                    NSWorkspace.shared.open(url)
                }
            }
        }
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            parent.status.busy = true; parent.status.failed = false
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { parent.status.busy = false }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { fail(error) }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { fail(error) }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { parent.status.failed = true; parent.status.busy = false }
        private func fail(_ error: Error) {
            guard (error as NSError).code != NSURLErrorCancelled, (error as NSError).code != 102 else { return }
            parent.status.failed = true; parent.status.busy = false
        }
    }
}
