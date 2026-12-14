import AppKit
import Combine
import WebKit

enum Dialog: String, Identifiable {
    case settings, search, library, account
    var id: String { rawValue }
}

@MainActor
final class Session: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    let web: WKWebView
    let account = YouTubeAccount()
    private(set) var accountList = AccountList.subscriptions
    @Published private(set) var canBack = false
    @Published private(set) var canForward = false
    @Published private(set) var current: URL?
    @Published private(set) var pageTitle: String?
    @Published private(set) var hasContent = false
    @Published private(set) var loading = false
    @Published private(set) var progress: Double = 0
    @Published private(set) var failure: String?
    @Published private(set) var message: String?
    @Published var dialog: Dialog?
    @Published var zoom: Int {
        didSet {
            web.pageZoom = Double(zoom) / 100
            UserDefaults.standard.set(zoom, forKey: "pageZoom")
        }
    }

    private var started = false
    private var retryURL: URL?
    private var notification: Task<Void, Never>?
    var windowTitle: String {
        guard let current else { return "MacTube" }
        if !YouTube.isShareable(current) { return current.host ?? "MacTube" }
        guard let pageTitle, !pageTitle.isEmpty, pageTitle != "YouTube" else { return "MacTube" }
        return pageTitle
    }
    var canShare: Bool {
        guard let current, failure == nil else { return false }
        return YouTube.isShareable(current)
    }
    var isWatching: Bool {
        guard let current, canShare, let page = current.pathComponents.dropFirst().first else { return false }
        return ["watch", "shorts", "live"].contains(page)
    }

    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.isElementFullscreenEnabled = true
        config.mediaTypesRequiringUserActionForPlayback = []
        web = WKWebView(frame: .zero, configuration: config)
        let saved = UserDefaults.standard.integer(forKey: "pageZoom")
        zoom = (50...200).contains(saved) ? saved : 100
        super.init()
        web.pageZoom = Double(zoom) / 100
        web.allowsBackForwardNavigationGestures = true
        web.navigationDelegate = self
        web.uiDelegate = self

        // pushState on YouTube changes the URL and history without a page load.
        web.publisher(for: \.url).receive(on: RunLoop.main).assign(to: &$current)
        web.publisher(for: \.title).receive(on: RunLoop.main).assign(to: &$pageTitle)
        web.publisher(for: \.canGoBack).receive(on: RunLoop.main).assign(to: &$canBack)
        web.publisher(for: \.canGoForward).receive(on: RunLoop.main).assign(to: &$canForward)
        web.publisher(for: \.isLoading).receive(on: RunLoop.main).assign(to: &$loading)
        web.publisher(for: \.estimatedProgress).receive(on: RunLoop.main).assign(to: &$progress)
    }

    func start() {
        if !started { open(YouTube.home) }
    }

    func showAccount(_ list: AccountList = .subscriptions, login: Bool = false) {
        accountList = list
        dialog = .account
        if login { account.signIn() }
    }

    func open(_ url: URL) {
        guard YouTube.isShareable(url) else { return }
        started = true
        dialog = nil
        failure = nil
        web.load(URLRequest(url: url))
    }

    func back() {
        failure = nil
        web.goBack()
    }
    func forward() {
        failure = nil
        web.goForward()
    }
    func reload() {
        if failure != nil {
            open(retryURL ?? YouTube.home)
        } else if web.reload() == nil {
            open(YouTube.home)
        }
    }

    func paste() {
        guard let text = NSPasteboard.general.string(forType: .string), let url = YouTube.url(text) else {
            notify("剪贴板中没有可打开的 YouTube 链接")
            return
        }
        open(url)
    }

    func copyLink() {
        guard canShare, let url = current else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString, forType: .string)
        notify("已复制链接")
    }

    func togglePlayback() {
        guard isWatching else { return }
        web.evaluateJavaScript("""
        if (['/watch', '/shorts/', '/live/'].some(path => location.pathname.startsWith(path))) {
            const player = document.querySelector('ytd-reel-video-renderer[is-active] video')
                || document.querySelector('video.html5-main-video');
            if (player) { player.paused ? player.play() : player.pause(); }
        }
        """, completionHandler: nil)
    }

    private func notify(_ text: String) {
        notification?.cancel()
        message = text
        notification = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { self?.message = nil }
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        if action.targetFrame?.isMainFrame == false {
            let allowed = ["https", "about", "data", "blob"].contains(url.scheme)
            decisionHandler(allowed ? .allow : .cancel)
            return
        }

        let clicked = action.navigationType == .linkActivated && action.request.httpMethod == "GET"
        switch YouTube.navigation(to: url, clicked: clicked) {
        case .inApp:
            decisionHandler(.allow)
        case .signIn:
            decisionHandler(.cancel)
            guard action.sourceFrame.isMainFrame, action.request.httpMethod == "GET" else { return }
            // A redirect can offer sign-in, but only an explicit click opens the browser.
            showAccount(login: clicked)
        case .external:
            decisionHandler(.cancel)
            NSWorkspace.shared.open(url)
        case .cancel:
            decisionHandler(.cancel)
        }
    }

    // New windows must follow the same sign-in policy as regular links.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard let url = action.request.url else { return nil }
        switch YouTube.navigation(to: url, clicked: false) {
        case .inApp: webView.load(action.request)
        case .signIn:
            if action.sourceFrame.isMainFrame, action.request.httpMethod == "GET" {
                showAccount(login: action.navigationType == .linkActivated)
            }
        default: break
        }
        return nil
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        // A server redirect may go directly to an account page.
        guard response.isForMainFrame, let url = response.response.url else { decisionHandler(.allow); return }
        let policy = YouTube.navigation(to: url, clicked: false)
        decisionHandler(policy == .inApp ? .allow : .cancel)
        if policy == .signIn { showAccount() }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        failure = nil
        retryURL = nil
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        hasContent = true
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        fail(error)
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        fail(error)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        fail(WKError(.webContentProcessTerminated))
    }
    private func fail(_ error: Error) {
        let issue = error as NSError
        if issue.domain == NSURLErrorDomain && issue.code == NSURLErrorCancelled { return }
        if issue.domain == "WebKitErrorDomain" && issue.code == 102 { return }
        let target = issue.userInfo[NSURLErrorFailingURLErrorKey] as? URL ?? current
        retryURL = target.flatMap { YouTube.isShareable($0) ? $0 : nil }
        failure = issue.localizedDescription
    }
}
