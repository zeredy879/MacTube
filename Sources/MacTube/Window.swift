import SwiftUI

struct Sidebar: View {
    @EnvironmentObject private var session: Session
    @State private var hover: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                IconButton("sidebar.left", "收起侧栏", size: 16) { session.sidebar = false }
            }.padding(.trailing, 4).frame(height: 45)
            Button { session.go(.home) } label: { Brand() }
                .buttonStyle(.plain).padding(.leading, 10).padding(.top, 4).padding(.bottom, 22)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    item(.home, "house", "house.fill")
                    item(.updates, "rectangle.stack", "rectangle.stack.fill")
                    item(.web(YouTube.home), "play.rectangle", "play.rectangle.fill")
                    section("资料库")
                    item(.later, "clock", "clock.fill", count: session.collection.later.count)
                    item(.favorites, "heart", "heart.fill", count: session.collection.favorites.count)
                    item(.history, "clock.arrow.circlepath", "clock.arrow.circlepath")
                    section("固定频道", add: true)
                    ForEach(session.collection.channels) { channel in
                        channelRow(channel)
                    }
                    if session.collection.channels.isEmpty {
                        Button("添加频道") { session.dialog = .channel }.buttonStyle(.link).padding(.leading, 10)
                    }
                }.padding(.bottom, 10)
            }.scrollIndicators(.hidden)
            Divider().padding(.horizontal, 8).padding(.top, 5)
            Button { session.dialog = .settings } label: {
                HStack(spacing: 11) {
                    Image(systemName: "gearshape").font(.system(size: 16)).frame(width: 22)
                    Text("设置").font(.system(size: 13))
                    Spacer()
                    Text("⌘ ,").foregroundStyle(.tertiary).font(.system(size: 12))
                }.padding(.horizontal, 10).frame(height: 35).contentShape(Rectangle())
                    .background(hover == "settings" ? Color.primary.opacity(0.06) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
            }.buttonStyle(.plain).padding(.vertical, 9).onHover { hover = $0 ? "settings" : nil }
        }.padding(.horizontal, 12).frame(width: 204).background(.regularMaterial)
    }

    private func section(_ name: String, add: Bool = false) -> some View {
        HStack {
            Text(name).font(.system(size: 11.5, weight: .medium)).foregroundStyle(.secondary)
            Spacer()
            if add { IconButton("plus", "固定频道", size: 12) { session.dialog = .channel } }
        }.padding(.leading, 10).padding(.trailing, 3).frame(height: 25).padding(.top, 19)
    }
    private func item(_ route: Route, _ icon: String, _ active: String, count: Int = 0) -> some View {
        let current = session.route == route
        return Button { session.go(route) } label: {
            HStack(spacing: 11) {
                Image(systemName: current ? active : icon).font(.system(size: 15, weight: .medium))
                    .foregroundStyle(current ? Color.signal : Color.primary.opacity(0.76)).frame(width: 22)
                Text(route.title).font(.system(size: 13.5, weight: current ? .semibold : .regular))
                Spacer()
                if count > 0 { Text("\(count)").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary) }
                if route == .web(YouTube.home) { Image(systemName: "arrow.up.right").font(.caption2).foregroundStyle(.secondary) }
            }.padding(.horizontal, 10).frame(height: 35).contentShape(Rectangle())
                .background(current ? Color.primary.opacity(0.085) : Color.primary.opacity(hover == route.title ? 0.045 : 0), in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain).onHover { hover = $0 ? route.title : nil }
    }
    private func channelRow(_ channel: Channel) -> some View {
        let current = session.route == .channel(channel) || session.route == .web(channel.url)
        return Button { session.openChannel(channel.id, title: channel.title) } label: {
            HStack(spacing: 11) {
                ChannelIcon(name: channel.title, size: 22)
                Text(channel.title).lineLimit(1).font(.system(size: 12.5, weight: current ? .semibold : .regular))
                Spacer(minLength: 0)
            }.padding(.horizontal, 10).frame(height: 33).contentShape(Rectangle())
                .background(Color.primary.opacity(current ? 0.085 : (hover == channel.id ? 0.045 : 0)), in: RoundedRectangle(cornerRadius: 8))
        }.buttonStyle(.plain).onHover { hover = $0 ? channel.id : nil }
            .contextMenu {
                Button("在 YouTube 打开") { session.go(.web(channel.url)) }
                Button("复制频道链接") { session.copy(channel.url) }
                Divider()
                Button("从侧栏移除", role: .destructive) { session.pin(channel) }
            }
    }
}

struct Toolbar: View {
    @EnvironmentObject private var session: Session
    @FocusState private var focused: Bool
    var body: some View {
        HStack(spacing: 3) {
            if !session.sidebar {
                IconButton("sidebar.left", "展开侧栏", size: 16) { session.sidebar = true }
            }
            IconButton("chevron.left", "后退", size: 14) { session.back() }.disabled(!session.canBack)
            IconButton("chevron.right", "前进", size: 14) { session.next() }.disabled(!session.canForward)
            Spacer(minLength: 15)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary)
                TextField("搜索 YouTube 或粘贴视频链接", text: $session.query)
                    .textFieldStyle(.plain).focused($focused).font(.system(size: 13.5))
                    .onSubmit { focused = false; session.search(session.query) }
                    .onExitCommand { focused = false }
                    .onChange(of: session.focusRequest) { _, _ in
                        focused = true
                        DispatchQueue.main.async { (NSApp.keyWindow?.firstResponder as? NSTextView)?.selectAll(nil) }
                    }
                if session.query.isEmpty {
                    Text("⌘ K").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(.secondary.opacity(0.22), lineWidth: 0.8))
                } else {
                    Button { session.query = ""; focused = true } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .buttonStyle(.plain).help("清空搜索框")
                }
            }.padding(.horizontal, 12).frame(maxWidth: 446).frame(height: 35)
                .background(Color.primary.opacity(0.052), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(focused ? Color.accentColor.opacity(0.7) : Color.primary.opacity(0.05), lineWidth: focused ? 1.6 : 0.8))
                .contentShape(Rectangle()).onTapGesture { focused = true }
                .overlay(alignment: .top) {
                    if focused { suggestions.offset(y: 42) }
                }.zIndex(10)
            Spacer(minLength: 15)
            IconButton("link", "从剪贴板打开 YouTube 链接", size: 16) { session.paste() }
            IconButton(session.collection.listMode ? "square.grid.2x2" : "list.bullet", session.collection.listMode ? "切换为网格" : "切换为列表", size: 16) {
                session.collection.listMode.toggle()
            }
        }.padding(.leading, session.sidebar ? 19 : 84).padding(.trailing, 23).frame(height: 65)
            .onChange(of: session.route) { _, _ in focused = false }
    }

    @ViewBuilder private var suggestions: some View {
        let query = session.query.trimmingCharacters(in: .whitespacesAndNewlines)
        let hits = query.isEmpty ? [] : Array(session.library.filter { $0.matches(query) }.prefix(4))
        let recent = query.isEmpty ? Array(session.collection.searches.prefix(5)) : []
        if !hits.isEmpty || !recent.isEmpty {
            VStack(spacing: 2) {
                ForEach(recent, id: \.self) { term in
                    suggestion("clock.arrow.circlepath", term) { focused = false; session.search(term) }
                }
                ForEach(hits) { video in
                    suggestion("play.rectangle", video.title) { focused = false; session.play(video) }
                }
                if !hits.isEmpty {
                    Divider()
                    suggestion("magnifyingglass", "在 YouTube 搜索「\(query)」") { focused = false; session.search(query) }
                }
            }.padding(7).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(.primary.opacity(0.1)))
                .shadow(color: .black.opacity(0.14), radius: 13, y: 6)
        }
    }
    private func suggestion(_ symbol: String, _ title: String, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack {
                Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 21)
                Text(title).lineLimit(1)
                Spacer()
            }.padding(.horizontal, 8).frame(height: 30).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

struct MainWindow: View {
    @EnvironmentObject private var session: Session
    var body: some View {
        HStack(spacing: 0) {
            if session.sidebar {
                Sidebar()
                Rectangle().fill(Color.thinLine).frame(width: 1)
            }
            VStack(spacing: 0) {
                Toolbar().zIndex(10)
                content.frame(maxWidth: .infinity, maxHeight: .infinity).id(session.route)
            }.background(Color.canvas)
        }.overlay(alignment: .bottom) {
            if let message = session.message {
                Text(message).font(.system(size: 13, weight: .medium)).padding(.horizontal, 18).padding(.vertical, 10)
                    .background(.regularMaterial, in: Capsule()).shadow(color: .black.opacity(0.13), radius: 8, y: 3)
                    .padding(.bottom, 23).allowsHitTesting(false)
            }
        }.sheet(item: $session.dialog) { dialog in
            switch dialog {
            case .settings: SettingsSheet().environmentObject(session)
            case .channel: AddChannelSheet().environmentObject(session)
            }
        }.preferredColorScheme(session.appearance).ignoresSafeArea(.container, edges: .top)
            .frame(minWidth: 870, minHeight: 590)
    }

    @ViewBuilder private var content: some View {
        switch session.route {
        case .home: Explore()
        case .later, .history, .favorites: LibraryPage(route: session.route)
        case .watch(let video, let start): WatchPage(video: video, start: start)
        case .updates: FeedPage()
        case .channel(let channel): FeedPage(channel: channel)
        case .search(let term): SearchPageView(term: term)
        case .web(let url): WebPage(url: url, openVideos: YouTube.link(url.absoluteString) == nil)
        }
    }
}
