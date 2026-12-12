import SwiftUI

#if !SNAPSHOT
@main
struct MacTubeApp: App {
    @StateObject private var session = Session()
    @NSApplicationDelegateAdaptor(ApplicationDelegate.self) private var delegate

    var body: some Scene {
        Window("MacTube", id: "main") {
            MainWindow().environmentObject(session)
                .onOpenURL { url in
                    guard url.scheme == "mactube", url.host == "open",
                          let text = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "url" })?.value,
                          let link = YouTube.link(text) else { return }
                    session.play(link)
                }
        }.windowStyle(.hiddenTitleBar).defaultSize(width: 1180, height: 790)
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button("设置…") { session.dialog = .settings }.keyboardShortcut(",")
                }
                CommandGroup(replacing: .newItem) {
                    Button("搜索 YouTube") { session.focusRequest += 1 }.keyboardShortcut("k")
                    Button("从剪贴板打开视频") { session.paste() }.keyboardShortcut("o")
                }
                CommandMenu("导航") {
                    Button("后退") { session.back() }.keyboardShortcut("[").disabled(!session.canBack)
                    Button("前进") { session.next() }.keyboardShortcut("]").disabled(!session.canForward)
                    Divider()
                    Button("探索") { session.go(.home) }.keyboardShortcut("1")
                    Button("频道动态") { session.go(.updates) }.keyboardShortcut("2")
                    Button("稍后观看") { session.go(.later) }.keyboardShortcut("3")
                    Button("我的收藏") { session.go(.favorites) }.keyboardShortcut("4")
                    Button("观看记录") { session.go(.history) }.keyboardShortcut("5")
                    Divider()
                    Button("播放或暂停") { session.playerCommand += 1 }.keyboardShortcut("p", modifiers: [.command, .shift]).disabled(!session.isWatching)
                    Button("显示或隐藏侧栏") { session.sidebar.toggle() }.keyboardShortcut("s", modifiers: [.command, .control])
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
