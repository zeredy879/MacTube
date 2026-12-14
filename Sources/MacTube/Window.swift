import SwiftUI
import WebKit

struct SiteView: NSViewRepresentable {
    let web: WKWebView
    func makeNSView(context: Context) -> WKWebView { web }
    func updateNSView(_ view: WKWebView, context: Context) {}
}

struct MainWindow: View {
    @EnvironmentObject private var session: Session

    var body: some View {
        ZStack {
            SiteView(web: session.web)
            if let error = session.failure {
                ContentUnavailableView {
                    Label(tr("Couldn’t load the page"), systemImage: "wifi.exclamationmark")
                } description: {
                    Text(error)
                } actions: {
                    Button(tr("Go Home")) { session.open(YouTube.home) }
                    Button(tr("Retry")) { session.reload() }.buttonStyle(.borderedProminent)
                }.background(.background)
            } else if !session.hasContent {
                ProgressView(tr("Loading YouTube…"))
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
                Button(tr("Back"), systemImage: "chevron.left") { session.back() }
                    .help(tr("Back") + " (⌘[)").disabled(!session.canBack)
                Button(tr("Forward"), systemImage: "chevron.right") { session.forward() }
                    .help(tr("Forward") + " (⌘])").disabled(!session.canForward)
                Button(tr("Home"), systemImage: "house") { session.open(YouTube.home) }.help(tr("Home") + " (⌘1)")
                Button(tr("Reload"), systemImage: "arrow.clockwise") { session.reload() }.help(tr("Reload") + " (⌘R)")
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Button(tr("Copy Link"), systemImage: "link") { session.copyLink() }
                    .help(tr("Copy Current Link") + " (⇧⌘C)").disabled(!session.canShare)
                Menu(tr("More"), systemImage: "ellipsis.circle") {
                    Button(tr("Search or Open Link…")) { session.dialog = .search }
                    Button(tr("Open Link from Clipboard")) { session.paste() }
                    Button(tr("Open in Browser")) { session.openInBrowser() }
                    Divider()
                    Button(tr("Local Library…")) { session.dialog = .library }
                    Button(tr("Settings…")) { session.dialog = .settings }
                }.menuIndicator(.hidden).help(tr("More"))
            }
        }
        .onAppear { session.start() }
        .sheet(item: $session.dialog) { dialog in
            switch dialog {
            case .settings: SettingsSheet()
            case .search: SearchSheet()
            case .library: LibrarySheet()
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
            Text(tr("Search YouTube or open a link")).font(.headline)
            TextField(tr("Keywords, @channel or YouTube link"), text: $input).focused($focused)
                .textFieldStyle(.roundedBorder).controlSize(.large)
            HStack {
                if !input.isEmpty, YouTube.destination(input) == nil {
                    Text(tr("Enter a valid YouTube link")).foregroundStyle(.secondary)
                }
                Spacer()
                Button(tr("Cancel")) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(tr("Open")) {
                    if let target = YouTube.destination(input) { session.open(target) }
                }.keyboardShortcut(.defaultAction).disabled(YouTube.destination(input) == nil)
            }
        }.padding(22).frame(width: 480).onAppear { focused = true }
    }
}
