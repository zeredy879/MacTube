import SwiftUI
import WebKit

enum PlaybackEvent {
    case ready, progress(Int, Int), failed(Int)
}

enum PlayerDocument {
    static var origin: String { "https://" + (Bundle.main.bundleIdentifier ?? "app.mactube.desktop").lowercased() }
    static func html(id: String, start: Int) -> String {
        guard YouTube.isVideoID(id) else { return "" }
        return """
        <!doctype html><html><head>
        <meta name="viewport" content="width=device-width,initial-scale=1">
        <meta name="referrer" content="strict-origin-when-cross-origin">
        <style>html,body,#player{width:100%;height:100%;margin:0;overflow:hidden;background:#000;border:0}</style>
        </head><body><div id="player"></div>
        <script>
        const report=(event, values={})=>window.webkit.messageHandlers.playback.postMessage({event,...values});
        let player, started=false;
        function progress(ended=false) {
          if (!started || !player || !player.getCurrentTime) return;
          const duration = Math.max(0,Math.floor(player.getDuration()||0));
          const seconds = ended ? duration : Math.max(0,Math.floor(player.getCurrentTime()||0));
          if (Number.isFinite(duration) && Number.isFinite(seconds)) report('progress',{duration,seconds});
        }
        window.togglePlayback=()=>{
          if (!player || !player.getPlayerState) return;
          player.getPlayerState()===1 ? player.pauseVideo() : player.playVideo();
        };
        window.onYouTubeIframeAPIReady=()=>{
          player=new YT.Player('player',{
            width:'100%',height:'100%',videoId:'\(id)',
            playerVars:{autoplay:1,playsinline:1,controls:1,fs:1,hl:'zh-CN',start:\(min(604800, max(0, start))),origin:'\(origin)'},
            events:{
              onReady:()=>report('ready'),
              onError:e=>report('error',{code:e.data}),
              onAutoplayBlocked:()=>report('ready'),
              onStateChange:e=>{
                if (e.data===1) { started=true; progress(); }
                if (e.data===2 || e.data===0) progress(e.data===0);
              }
            }
          });
        };
        setInterval(()=>{if(started && player.getPlayerState()===1)progress()},5000);
        </script>
        <script src="https://www.youtube.com/iframe_api" onerror="report('error',{code:-1})"></script>
        </body></html>
        """
    }
}

struct PlayerSurface: NSViewRepresentable {
    let id: String
    let start: Int
    let command: Int
    let event: (PlaybackEvent) -> Void
    func makeCoordinator() -> Bridge { Bridge(command: command, event: event) }
    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.userContentController.add(context.coordinator, name: "playback")
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.underPageBackgroundColor = .black
        view.loadHTMLString(PlayerDocument.html(id: id, start: start), baseURL: URL(string: PlayerDocument.origin + "/"))
        return view
    }
    func updateNSView(_ view: WKWebView, context: Context) {
        context.coordinator.event = event
        if context.coordinator.command != command {
            context.coordinator.command = command
            view.evaluateJavaScript("window.togglePlayback?.()")
        }
    }
    static func dismantleNSView(_ view: WKWebView, coordinator: Bridge) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "playback")
        view.navigationDelegate = nil
        view.stopLoading()
        view.pauseAllMediaPlayback()
        view.loadHTMLString("", baseURL: nil)
    }

    @MainActor final class Bridge: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var command: Int
        var event: (PlaybackEvent) -> Void
        init(command: Int, event: @escaping (PlaybackEvent) -> Void) { self.command = command; self.event = event }
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, let data = message.body as? [String: Any] else { return }
            switch data["event"] as? String {
            case "ready": event(.ready)
            case "progress":
                guard let seconds = data["seconds"] as? Int, let duration = data["duration"] as? Int,
                      (0...315360000).contains(seconds), (0...315360000).contains(duration) else { return }
                event(.progress(seconds, duration))
            case "error": event(.failed(data["code"] as? Int ?? -1))
            default: break
            }
        }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { event(.failed(-1)) }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if action.targetFrame?.isMainFrame == false { decisionHandler(.allow); return }
            guard let url = action.request.url else { decisionHandler(.cancel); return }
            if url.absoluteString == PlayerDocument.origin + "/" || url.absoluteString == "about:blank" {
                decisionHandler(.allow)
            } else {
                if action.navigationType == .linkActivated, url.scheme == "https" { NSWorkspace.shared.open(url) }
                decisionHandler(.cancel)
            }
        }
    }
}

struct WatchPage: View {
    @EnvironmentObject private var session: Session
    @State private var video: Video
    @State private var start: Int
    @State private var ready = false
    @State private var failure: Int?
    @State private var attempt = 0
    @State private var seconds = 0
    @State private var wide = false

    init(video: Video, start: Int) {
        _video = State(initialValue: video)
        _start = State(initialValue: start)
        _seconds = State(initialValue: start)
    }

    private var queue: [Video] {
        let candidates = session.collection.later + Catalog.videos.filter { $0.topic == video.topic } + Catalog.videos
        var seen: Set<String> = [video.id]
        return candidates.filter { seen.insert($0.id).inserted }
    }

    var body: some View {
        GeometryReader { proxy in
            let split = !wide && proxy.size.width >= 895 && proxy.size.height >= 525
            let width = max(360, proxy.size.width - (split ? 355 : 48))
            let height = max(235, min(width * 9 / 16, proxy.size.height - 144))
            HStack(alignment: .top, spacing: 22) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        player.frame(height: height).clipShape(RoundedRectangle(cornerRadius: 13))
                        HStack(alignment: .top, spacing: 5) {
                            Text(video.title).font(.system(size: 19, weight: .bold))
                                .lineLimit(3).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                            if proxy.size.width >= 895 {
                                IconButton(wide ? "rectangle.split.2x1" : "rectangle.expand.vertical", wide ? "显示待播列表" : "影院模式") { wide.toggle() }
                            }
                        }
                        HStack(spacing: 9) {
                            ChannelIcon(name: video.author, size: 31)
                            Button(video.author) { if let id = video.channel { session.openChannel(id, title: video.author) } }
                                .buttonStyle(.plain).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                            Spacer()
                            SmallAction(title: session.favorite(video) ? "已收藏" : "收藏", icon: session.favorite(video) ? "heart.fill" : "heart", selected: session.favorite(video)) { session.toggleFavorite(video) }
                            SmallAction(title: session.later(video) ? "已加入" : "稍后观看", icon: session.later(video) ? "checkmark" : "clock", selected: session.later(video)) { session.toggleLater(video) }
                            Menu {
                                Button("从头播放") { retry(from: 0) }
                                Button("复制链接") { session.copy(video.url) }
                                Button("复制带当前时间的链接") { session.copy(YouTube.watch(video.id, at: seconds)) }
                                Divider()
                                Button("在 YouTube 观看") { session.go(.web(YouTube.watch(video.id, at: seconds))) }
                                Button("在浏览器中打开") { NSWorkspace.shared.open(YouTube.watch(video.id, at: seconds)) }
                            } label: { Image(systemName: "ellipsis.circle").font(.title3) }
                                .menuIndicator(.hidden).menuStyle(.borderlessButton).fixedSize().accessibilityLabel("更多播放选项")
                        }
                        if !split {
                            Text("接下来播放").font(.title3.bold()).padding(.top, 12)
                            Gallery(videos: queue)
                        }
                    }.padding(.bottom, 30)
                }
                if split {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 15) {
                            Text("接下来播放").font(.system(size: 17, weight: .bold))
                            ForEach(queue) { Tile(video: $0, compact: true) }
                        }.padding(.bottom, 26)
                    }.frame(width: 285)
                }
            }.padding(.horizontal, 24).padding(.top, 6)
        }.task(id: video.id) {
            guard video.author == "YouTube", let info = try? await VideoService.details(for: video.id),
                  !Task.isCancelled else { return }
            video = info
            session.collection.enrich(info)
        }
    }

    private var player: some View {
        ZStack {
            Color.black
            if let failure {
                EmptyPage(icon: "play.slash", title: failure == -1 ? "无法连接到 YouTube 播放器" : "此视频暂时无法嵌入播放",
                          subtitle: failure == -1 ? "检查网络后重试，或打开 YouTube 观看。" : "可以尝试前往视频原页观看。播放器错误 \(failure)。") {
                    Button("重试") { retry(from: seconds) }
                    Button("在 YouTube 观看") { session.go(.web(YouTube.watch(video.id, at: seconds))) }
                    Button("打开浏览器") { NSWorkspace.shared.open(YouTube.watch(video.id, at: seconds)) }
                }.environment(\.colorScheme, .dark)
            } else {
                if !ready { ProgressView().controlSize(.large).environment(\.colorScheme, .dark) }
                PlayerSurface(id: video.id, start: start, command: session.playerCommand) { event in
                    switch event {
                    case .ready: ready = true
                    case .failed(let error): failure = error
                    case .progress(let position, let duration):
                        seconds = position
                        if session.collection.trackHistory {
                            session.collection.record(video, seconds: position, duration: video.duration == "直播" ? 0 : duration)
                        }
                    }
                }.id(attempt).opacity(ready ? 1 : 0.01).task(id: attempt) {
                    try? await Task.sleep(for: .seconds(20))
                    if !Task.isCancelled && !ready { failure = -1 }
                }
            }
        }
    }

    private func retry(from position: Int) {
        start = position; seconds = position; ready = false; failure = nil; attempt += 1
    }
}
