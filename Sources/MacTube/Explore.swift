import SwiftUI

struct Spotlight: View {
    @EnvironmentObject private var session: Session
    private var video: Video { Catalog.features[session.featuredIndex] }
    private func advance(_ offset: Int) {
        let count = Catalog.features.count
        withAnimation(.easeInOut(duration: 0.24)) { session.featuredIndex = (session.featuredIndex + offset + count) % count }
    }
    var body: some View {
        GeometryReader { frame in
            ZStack(alignment: .leading) {
                Color.black
                Poster(video: video).id(video.id).transition(.opacity)
                LinearGradient(stops: [
                    .init(color: Color.black.opacity(0.79), location: 0),
                    .init(color: Color.black.opacity(0.46), location: 0.38),
                    .init(color: Color.black.opacity(0.02), location: 0.80)
                ], startPoint: .leading, endPoint: .trailing)
                LinearGradient(colors: [.clear, .black.opacity(0.30)], startPoint: .center, endPoint: .bottom)
                Color.clear.contentShape(Rectangle()).onTapGesture { session.play(video) }
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 7) {
                        Image(systemName: "sparkles").font(.system(size: 13, weight: .semibold))
                        Text("精选放映").tracking(1.4)
                    }.font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                    Spacer().frame(height: 13)
                    Text(Catalog.headlines[video.id] ?? video.title)
                        .font(.system(size: frame.size.width > 820 ? 36 : 30, weight: .bold))
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer().frame(height: 8)
                    Text("\(video.author)   ·   \(subtitle)")
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(.white.opacity(0.82))
                    Spacer().frame(height: 25)
                    HStack(spacing: 10) {
                        Button { session.play(video) } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "play.fill").font(.system(size: 12))
                                Text("立即播放").font(.system(size: 13, weight: .semibold))
                            }.foregroundStyle(.black).padding(.horizontal, 19).frame(height: 36).background(.white, in: Capsule())
                        }.buttonStyle(.plain)
                        circleButton(session.later(video) ? "checkmark" : "plus", session.later(video) ? "从稍后观看移除" : "加入稍后观看", size: 36) {
                            session.toggleLater(video)
                        }
                    }
                }.padding(.leading, frame.size.width > 760 ? 36 : 28).id(video.id)
                VStack {
                    Spacer()
                    HStack(spacing: 7) {
                        Spacer()
                        ForEach(Catalog.features.indices, id: \.self) { i in
                            Button { advance(i - session.featuredIndex) } label: {
                                Capsule().fill(.white.opacity(i == session.featuredIndex ? 1 : 0.46))
                                    .frame(width: i == session.featuredIndex ? 17 : 6, height: 6)
                                    .frame(height: 24).contentShape(Rectangle())
                            }.buttonStyle(.plain).accessibilityLabel("第 \(i + 1) 个精选视频")
                        }
                        Spacer().frame(width: 5)
                        circleButton("chevron.left", "上一个视频") { advance(-1) }
                        circleButton("chevron.right", "下一个视频") { advance(1) }
                    }
                }.padding(.trailing, 19).padding(.bottom, 17)
            }.foregroundStyle(.white).clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
                .contextMenu { VideoMenu(video: video) }
        }
    }
    private var subtitle: String {
        switch video.id {
        case "yQNEKTOL_oA": "国际空间站 4K 影像"
        case "sCNlt5nvSI8": "FKJ 玻利维亚盐沼演出"
        case "WhWc3b3KhnY": "Spring 动画短片"
        default: "空间计算体验评测"
        }
    }
    private func circleButton(_ icon: String, _ title: String, size: CGFloat = 30, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: size == 30 ? 12 : 16, weight: .semibold))
                .frame(width: size, height: size).background(.white.opacity(0.18), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.23), lineWidth: 0.7))
                .contentShape(Circle())
        }.buttonStyle(.plain).help(title).accessibilityLabel(title)
    }
}

struct Explore: View {
    @EnvironmentObject private var session: Session
    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Spotlight().frame(height: min(324, max(223, geo.size.width * 0.272)))
                    HStack(spacing: 6) {
                        Text("探索").font(.system(size: 23, weight: .bold))
                        Spacer()
                        ForEach(["全部", "科技", "音乐", "动画", "自然"], id: \.self) { topic in
                            let selected = topic == session.topic
                            Button { session.topic = topic } label: {
                                Text(topic).font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    .padding(.horizontal, 14).frame(height: 28)
                                    .foregroundStyle(selected ? Color.canvas : Color.primary.opacity(0.78))
                                    .background(selected ? Color.primary : Color.primary.opacity(0.055), in: Capsule())
                                    .contentShape(Capsule())
                            }.buttonStyle(.plain)
                        }
                    }.padding(.top, 25).padding(.bottom, 16)
                    Gallery(videos: Catalog.videos.filter { video in
                        session.topic == "全部" ? video.id != Catalog.features[session.featuredIndex].id : video.topic == session.topic
                    })
                }.padding(.horizontal, 27).padding(.bottom, 35).padding(.top, 6)
            }
        }
    }
}

struct LibraryPage: View {
    @EnvironmentObject private var session: Session
    let route: Route
    @State private var clearing = false
    @State private var filter = ""
    private var all: [Video] {
        if route == .later { return session.collection.later }
        if route == .favorites { return session.collection.favorites }
        return session.collection.history.map(\.video)
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(route.title).font(.system(size: 24, weight: .bold))
                Text("\(all.count)").font(.title3).foregroundStyle(.secondary)
                Spacer()
                if !all.isEmpty {
                    TextField("筛选视频", text: $filter).textFieldStyle(.roundedBorder).frame(width: 160)
                    if route == .history {
                        SmallAction(title: "清空记录", icon: "trash") { clearing = true }
                    }
                }
            }.padding(.horizontal, 27).padding(.top, 8).padding(.bottom, 22)
            let videos = filter.isEmpty ? all : all.filter { $0.matches(filter) }
            if videos.isEmpty {
                EmptyPage(icon: all.isEmpty ? (route == .favorites ? "heart" : "clock") : "magnifyingglass",
                          title: all.isEmpty ? "这里还没有视频" : "没有匹配的视频",
                          subtitle: !all.isEmpty ? "换个词搜索，或清除筛选条件。" : hint) {
                    if !all.isEmpty { Button("清除筛选") { filter = "" } }
                    else { Button("前往探索") { session.go(.home) } }
                }
            } else {
                ScrollView { Gallery(videos: videos).padding(.horizontal, 27).padding(.bottom, 30) }
            }
        }.confirmationDialog("清空本机观看记录和播放进度？", isPresented: $clearing, titleVisibility: .visible) {
            Button("清空记录", role: .destructive) { session.collection.history.removeAll() }
            Button("取消", role: .cancel) {}
        }
    }

    private var hint: String {
        if route == .history { return session.collection.trackHistory ? "在播放器里开始观看后，视频会出现在这里。" : "已暂停记录。可以在设置里重新开启。" }
        return route == .later ? "点击视频旁的更多菜单，选择「加入稍后观看」。" : "点击播放器下方的爱心，就能在这里找到收藏的视频。"
    }
}

struct FeedPage: View {
    @EnvironmentObject private var session: Session
    var channel: Channel?
    @State private var videos: [Video] = []
    @State private var errors = 0
    @State private var busy = false
    @State private var reload = 0
    private var channels: [Channel] { channel.map { [$0] } ?? session.collection.channels.filter(\.hasFeed) }
    private var fallback: URL { channel?.url ?? YouTube.home }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 11) {
                if let channel { ChannelIcon(name: channel.title, size: 34) }
                Text(channel?.title ?? "频道动态").font(.system(size: 24, weight: .bold)).lineLimit(1)
                if busy { ProgressView().controlSize(.small) }
                Spacer()
                if let channel {
                    let pinned = session.collection.channels.contains { $0.id == channel.id }
                    SmallAction(title: pinned ? "已固定" : "固定频道", icon: pinned ? "pin.fill" : "pin", selected: pinned) { session.pin(channel) }
                    IconButton("globe", "在 YouTube 查看频道") { session.go(.web(channel.url)) }
                } else { SmallAction(title: "添加频道", icon: "plus") { session.dialog = .channel } }
                IconButton("arrow.clockwise", "刷新频道") { reload += 1 }.disabled(busy)
            }.padding(.horizontal, 27).padding(.vertical, 12)
            if videos.isEmpty && !busy {
                EmptyPage(icon: errors > 0 ? "wifi.exclamationmark" : "play.rectangle.on.rectangle",
                          title: errors > 0 ? "暂时无法加载频道动态" : "暂无更新",
                          subtitle: errors > 0 ? "请检查网络连接，也可以直接打开 YouTube 页面。" : "使用频道 ID 固定频道后，最新视频会显示在这里。") {
                    Button("重试") { reload += 1 }
                    Button("打开 YouTube") { session.go(.web(fallback)) }
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if errors > 0 { Text("有 \(errors) 个频道暂时无法更新").foregroundStyle(.secondary) }
                        Gallery(videos: videos)
                    }.padding(.horizontal, 27).padding(.vertical, 12)
                }
            }
        }.task(id: channels.map(\.id).joined() + String(reload)) { await fetch() }
    }

    private func fetch() async {
        busy = true; errors = 0
        let sources = channels
        var results: [Video] = []
        await withTaskGroup(of: [Video]?.self) { group in
            for source in sources {
                group.addTask { try? await VideoService.feed(for: source) }
            }
            for await batch in group {
                guard !Task.isCancelled else { return }
                if let batch { results += batch }
                else { errors += 1 }
            }
        }
        guard !Task.isCancelled else { return }
        var seen = Set<String>()
        videos = results.sorted { ($0.published ?? .distantPast) > ($1.published ?? .distantPast) }
            .filter { seen.insert($0.id).inserted }
        busy = false
    }
}
