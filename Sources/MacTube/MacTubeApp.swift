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
                    if let target = YouTube.deepLink(url) { session.open(target) }
                }
        }
        .windowToolbarStyle(.unifiedCompact)
        .defaultSize(width: 1280, height: 830)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button(tr("Settings…")) { session.dialog = .settings }.keyboardShortcut(",")
            }
            CommandGroup(replacing: .newItem) {
                Button(tr("Search or Open Link…")) { session.dialog = .search }.keyboardShortcut("k")
                Button(tr("Open YouTube Link from Clipboard")) { session.paste() }.keyboardShortcut("o")
                Button(tr("Copy Current Link")) { session.copyLink() }.keyboardShortcut("c", modifiers: [.command, .shift])
                    .disabled(!session.canShare)
                Button(tr("Local Library…")) { session.dialog = .library }.keyboardShortcut("l", modifiers: [.command, .shift])
                Button(tr("Open in Browser")) { session.openInBrowser() }.keyboardShortcut("b", modifiers: [.command, .shift])
            }
            CommandMenu(tr("Navigate")) {
                Button(tr("Back")) { session.back() }.keyboardShortcut("[").disabled(!session.canBack)
                Button(tr("Forward")) { session.forward() }.keyboardShortcut("]").disabled(!session.canForward)
                Button(tr("Reload")) { session.reload() }.keyboardShortcut("r")
                Divider()
                Button(tr("Home")) { session.open(YouTube.home) }.keyboardShortcut("1")
                Button(tr("Subscriptions")) { session.open(YouTube.subscriptions) }.keyboardShortcut("2")
                Button(tr("Watch Later")) { session.open(YouTube.later) }.keyboardShortcut("3")
                Button(tr("Liked Videos")) { session.open(YouTube.liked) }.keyboardShortcut("4")
                Button(tr("History")) { session.open(YouTube.history) }.keyboardShortcut("5")
                Button(tr("Playlists")) { session.open(YouTube.playlists) }.keyboardShortcut("6")
                Divider()
                Button(tr("Play or Pause")) { session.togglePlayback() }.keyboardShortcut("p", modifiers: [.command, .shift])
                    .disabled(!session.isWatching)
            }
            CommandGroup(after: .toolbar) {
                Button(tr("Zoom In")) { session.zoom += 10 }.keyboardShortcut("=").disabled(session.zoom >= 200)
                Button(tr("Zoom Out")) { session.zoom -= 10 }.keyboardShortcut("-").disabled(session.zoom <= 50)
                Button(tr("Actual Size")) { session.zoom = 100 }.keyboardShortcut("0")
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
