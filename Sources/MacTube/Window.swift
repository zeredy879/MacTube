import SwiftUI
import WebKit

struct SiteView: NSViewRepresentable {
    let web: WKWebView
    func makeNSView(context: Context) -> WKWebView { web }
    func updateNSView(_ view: WKWebView, context: Context) {}
}

struct MainWindow: View {
    @EnvironmentObject private var session: Session
    @EnvironmentObject private var account: YouTubeAccount

    var body: some View {
        ZStack {
            SiteView(web: session.web)
            if let error = session.failure {
                ContentUnavailableView {
                    Label("网页加载失败", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(error)
                } actions: {
                    Button("返回首页") { session.open(YouTube.home) }
                    Button("重试") { session.reload() }.buttonStyle(.borderedProminent)
                }.background(.background)
            } else if !session.hasContent {
                ProgressView("正在载入 YouTube…")
                    .padding(18).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                    .allowsHitTesting(false)
            }
        }
        .frame(minWidth: 680, minHeight: 440)
        .overlay(alignment: .topLeading) {
            if session.loading {
                GeometryReader { proxy in
                    Rectangle().fill(.red).frame(width: proxy.size.width * session.progress, height: 2)
                }.allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottom) {
            if let message = session.message {
                Text(message).font(.body.weight(.medium)).padding(.horizontal, 18).padding(.vertical, 10)
                    .background(.regularMaterial, in: Capsule()).shadow(color: .black.opacity(0.13), radius: 8, y: 3)
                    .padding(.bottom, 23).allowsHitTesting(false)
            }
        }
        .navigationTitle(session.windowTitle)
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button("后退", systemImage: "chevron.left") { session.back() }
                    .help("后退 (⌘[)").disabled(!session.canBack)
                Button("前进", systemImage: "chevron.right") { session.forward() }
                    .help("前进 (⌘])").disabled(!session.canForward)
                Button("首页", systemImage: "house") { session.open(YouTube.home) }.help("首页 (⌘1)")
                Button("重新载入", systemImage: "arrow.clockwise") { session.reload() }.help("重新载入 (⌘R)")
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Button { session.showAccount(login: true) } label: {
                    if account.connected {
                        Label(account.profile?.title ?? "我的 YouTube", systemImage: "person.crop.circle.fill")
                            .lineLimit(1).frame(maxWidth: 160)
                    } else {
                        Label("登录", systemImage: "person.crop.circle")
                    }
                }
                .labelStyle(.titleAndIcon)
                .help(account.connected ? "查看账号、订阅和播放列表" : "使用默认浏览器登录 YouTube")
                Button("复制链接", systemImage: "link") { session.copyLink() }
                    .help("复制当前链接 (⇧⌘C)").disabled(!session.canShare)
                Menu("更多", systemImage: "ellipsis.circle") {
                    Button("搜索或打开链接…") { session.dialog = .search }
                    Button("从剪贴板打开链接") { session.paste() }
                    Divider()
                    Button("本机资料库…") { session.dialog = .library }
                    Button("设置…") { session.dialog = .settings }
                }.menuIndicator(.hidden).help("更多")
            }
        }
        .onAppear { session.start() }
        .task(id: account.accountID) { await account.loadProfile() }
        .sheet(item: $session.dialog) { dialog in
            switch dialog {
            case .settings: SettingsSheet()
            case .search: SearchSheet()
            case .library: LibrarySheet()
            case .account: AccountPanel(list: session.accountList)
            }
        }
    }
}

struct SearchSheet: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("搜索 YouTube 或打开链接").font(.headline)
            TextField("关键词、@频道或 YouTube 链接", text: $input).focused($focused)
                .textFieldStyle(.roundedBorder).controlSize(.large)
            HStack {
                if !input.isEmpty, YouTube.destination(input) == nil {
                    Text("请输入有效的 YouTube 链接").foregroundStyle(.secondary)
                }
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("打开") {
                    if let target = YouTube.destination(input) { session.open(target) }
                }.keyboardShortcut(.defaultAction).disabled(YouTube.destination(input) == nil)
            }
        }.padding(22).frame(width: 480).onAppear { focused = true }
    }
}
