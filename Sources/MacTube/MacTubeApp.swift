import SwiftUI

#if !SNAPSHOT
@main
struct MacTubeApp: App {
    @StateObject private var session = Session()
    @NSApplicationDelegateAdaptor(ApplicationDelegate.self) private var delegate

    var body: some Scene {
        Window("MacTube", id: "main") {
            MainWindow().environmentObject(session).environmentObject(session.account)
                .onOpenURL { url in
                    if let target = YouTube.deepLink(url) { session.open(target) }
                }
        }
        .windowToolbarStyle(.unifiedCompact)
        .defaultSize(width: 1280, height: 830)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("设置…") { session.dialog = .settings }.keyboardShortcut(",")
            }
            CommandGroup(replacing: .newItem) {
                Button("搜索或打开链接…") { session.dialog = .search }.keyboardShortcut("k")
                Button("从剪贴板打开 YouTube 链接") { session.paste() }.keyboardShortcut("o")
                Button("复制当前链接") { session.copyLink() }.keyboardShortcut("c", modifiers: [.command, .shift])
                    .disabled(!session.canShare)
                Button("本机资料库…") { session.dialog = .library }.keyboardShortcut("l", modifiers: [.command, .shift])
                Button("YouTube 账号…") { session.showAccount() }.keyboardShortcut("a", modifiers: [.command, .shift])
            }
            CommandMenu("导航") {
                Button("后退") { session.back() }.keyboardShortcut("[").disabled(!session.canBack)
                Button("前进") { session.forward() }.keyboardShortcut("]").disabled(!session.canForward)
                Button("重新载入") { session.reload() }.keyboardShortcut("r")
                Divider()
                Button("首页") { session.open(YouTube.home) }.keyboardShortcut("1")
                Button("订阅频道") { session.showAccount(.subscriptions) }.keyboardShortcut("2")
                Button("稍后观看") { session.open(YouTube.later) }.keyboardShortcut("3")
                Button("喜欢的视频") { session.open(YouTube.liked) }.keyboardShortcut("4")
                Button("观看记录") { session.open(YouTube.history) }.keyboardShortcut("5")
                Button("播放列表") { session.showAccount(.playlists) }.keyboardShortcut("6")
                Divider()
                Button("播放或暂停") { session.togglePlayback() }.keyboardShortcut("p", modifiers: [.command, .shift])
                    .disabled(!session.isWatching)
            }
            CommandGroup(after: .toolbar) {
                Button("放大") { session.zoom += 10 }.keyboardShortcut("=").disabled(session.zoom >= 200)
                Button("缩小") { session.zoom -= 10 }.keyboardShortcut("-").disabled(session.zoom <= 50)
                Button("实际大小") { session.zoom = 100 }.keyboardShortcut("0")
            }
        }
    }
}

final class ApplicationDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
#endif
