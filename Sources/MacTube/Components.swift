import SwiftUI

extension Color {
    static let signal = Color(red: 0.95, green: 0.17, blue: 0.23)
    static let canvas = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ?
            NSColor(srgbRed: 0.078, green: 0.080, blue: 0.09, alpha: 1) : .white
    })
    static let thinLine = Color.primary.opacity(0.09)
}

struct IconButton: View {
    let icon: String
    let help: String
    var size: CGFloat = 15
    var active = false
    var action: () -> Void
    @State private var hover = false
    @Environment(\.isEnabled) private var enabled

    init(_ icon: String, _ help: String, size: CGFloat = 15, active: Bool = false, action: @escaping () -> Void) {
        self.icon = icon; self.help = help; self.size = size; self.active = active; self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: size, weight: .medium))
                .foregroundStyle(active ? Color.signal : Color.primary.opacity(enabled ? 0.78 : 0.2))
                .frame(width: 30, height: 30)
                .background(hover && enabled ? Color.primary.opacity(0.07) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).help(help).accessibilityLabel(help).onHover { hover = $0 }
    }
}

struct SmallAction: View {
    let title: String
    let icon: String
    var selected = false
    var action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 12, weight: .medium)).lineLimit(1)
                .padding(.horizontal, 12).frame(height: 31)
                .foregroundStyle(selected ? Color.signal : Color.primary)
                .background(Color.primary.opacity(hover ? 0.115 : 0.06), in: Capsule())
                .contentShape(Capsule())
        }.buttonStyle(.plain).onHover { hover = $0 }
    }
}

struct Brand: View {
    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.31, blue: 0.34), .signal, Color(red: 0.88, green: 0.03, blue: 0.15)], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "play.fill").font(.system(size: 12, weight: .heavy)).offset(x: 1).foregroundStyle(.white)
            }.frame(width: 31, height: 23)
            Text("MacTube").font(.system(size: 21, weight: .bold)).tracking(-0.85)
        }
    }
}

struct ChannelIcon: View {
    let name: String
    var size: CGFloat = 25
    private var mark: (Color, String) {
        switch name {
        case "NASA Johnson": (.init(red: 0.11, green: 0.31, blue: 0.70), "globe.americas.fill")
        case "Marques Brownlee": (.init(red: 0.83, green: 0.12, blue: 0.16), "mountain.2.fill")
        case "3Blue1Brown": (.init(red: 0.09, green: 0.45, blue: 0.56), "eye.fill")
        case "Kurzgesagt": (.indigo, "bird.fill")
        case "Cercle": (.init(white: 0.19), "circle.circle")
        case "Blender Studio", "Blender": (.orange, "cube.fill")
        case "Lofi Girl": (.init(red: 0.76, green: 0.45, blue: 0.36), "headphones")
        case "Netflix": (.red, "film.fill")
        case "NPR Music": (.blue, "mic.fill")
        case "Scenic Relaxation": (.green, "leaf.fill")
        default: (.secondary, "")
        }
    }

    var body: some View {
        ZStack {
            Circle().fill(mark.0.gradient)
            if mark.1.isEmpty { Text(String(name.prefix(1)).uppercased()).font(.system(size: size * 0.5, weight: .semibold)) }
            else { Image(systemName: mark.1).font(.system(size: size * 0.54, weight: .medium)) }
        }.frame(width: size, height: size).foregroundStyle(.white).accessibilityHidden(true)
    }
}

@MainActor
enum Artwork {
    static let cache = NSCache<NSString, NSImage>()
    static func image(_ name: String) -> NSImage? {
        if let result = cache.object(forKey: name as NSString) { return result }
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: name, withExtension: "jpg", subdirectory: "Artwork"),
              let result = NSImage(contentsOf: url) else { return nil }
        cache.setObject(result, forKey: name as NSString)
        return result
    }
}

struct Poster: View {
    var video: Video
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.gray.opacity(0.13)
                if let artwork = video.artwork, let image = Artwork.image(artwork) {
                    Image(nsImage: image).resizable().interpolation(.high).scaledToFill()
                } else {
                    AsyncImage(url: video.thumbnail) { phase in
                        if let image = phase.image { image.resizable().scaledToFill() }
                        else if phase.error != nil { Image(systemName: "play.rectangle").font(.largeTitle).foregroundStyle(.secondary) }
                        else { ProgressView().controlSize(.small) }
                    }
                }
            }.frame(width: geo.size.width, height: geo.size.height).clipped()
        }
    }
}

struct VideoMenu: View {
    @EnvironmentObject private var session: Session
    let video: Video
    var body: some View {
        Button { session.play(video) } label: { Label("播放", systemImage: "play.fill") }
        Button { session.toggleLater(video) } label: {
            Label(session.later(video) ? "从稍后观看移除" : "加入稍后观看", systemImage: "clock")
        }
        Button { session.toggleFavorite(video) } label: {
            Label(session.favorite(video) ? "取消收藏" : "收藏视频", systemImage: "heart")
        }
        Divider()
        if let id = video.channel {
            Button("打开频道") { session.openChannel(id, title: video.author) }
            let pinned = session.collection.channels.contains { $0.id == id }
            Button(pinned ? "从侧栏移除频道" : "固定频道到侧栏") {
                session.pin(Channel(id: id, title: video.author))
            }
        }
        Button("复制链接") { session.copy(video.url) }
        Button("在浏览器中打开") { NSWorkspace.shared.open(video.url) }
        if session.route == .history {
            Divider()
            Button("移除这条记录", role: .destructive) {
                session.collection.history.removeAll { $0.video.id == video.id }
            }
        }
    }
}

struct Thumbnail: View {
    let video: Video
    @EnvironmentObject private var session: Session
    @State private var hover = false
    var small = false

    var body: some View {
        Button { session.play(video) } label: {
            Poster(video: video)
                .aspectRatio(16/9, contentMode: .fit)
                .overlay {
                    if hover {
                        ZStack {
                            Color.black.opacity(0.12)
                            Image(systemName: "play.fill").font(.system(size: small ? 12 : 18))
                                .foregroundStyle(.white).offset(x: 1)
                                .frame(width: small ? 32 : 46, height: small ? 32 : 46)
                                .background(.black.opacity(0.55), in: Circle())
                        }
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    if let duration = video.duration {
                        Text(duration).font(.system(size: 11, weight: .semibold)).monospacedDigit()
                            .foregroundStyle(.white).padding(.horizontal, 6).padding(.vertical, 3)
                            .background(duration == "直播" ? Color.signal : Color.black.opacity(0.78), in: RoundedRectangle(cornerRadius: 5))
                            .padding(7)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    if let progress = session.collection.history.first(where: { $0.video.id == video.id }),
                       progress.duration > 0, progress.seconds > 0 {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Color.black.opacity(0.35)
                                Color.signal.frame(width: geo.size.width * min(1, CGFloat(progress.seconds)/CGFloat(progress.duration)))
                            }
                        }.frame(height: 3)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: small ? 7 : 12, style: .continuous))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hover = $0 }.accessibilityLabel("播放 \(video.title)")
    }
}

struct Tile: View {
    @EnvironmentObject private var session: Session
    var video: Video
    var horizontal = false
    var compact = false
    private var detail: some View {
        HStack(alignment: .top, spacing: 9) {
            if !compact {
                Button {
                    if let id = video.channel { session.openChannel(id, title: video.author) }
                    else { session.play(video) }
                } label: { ChannelIcon(name: video.author, size: horizontal ? 24 : 30) }
                    .buttonStyle(.plain).help(video.author)
            }
            VStack(alignment: .leading, spacing: 5) {
                Button { session.play(video) } label: {
                    Text(video.title).font(.system(size: compact ? 12.5 : 14, weight: .semibold))
                        .multilineTextAlignment(.leading).lineLimit(2).lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }.buttonStyle(.plain).help(video.title)
                HStack(spacing: 5) {
                    Text(video.author)
                    if !compact, let date = video.published {
                        Text("·")
                        Text(date, style: .date)
                    } else if !compact, let topic = video.topic {
                        Text("·  " + topic)
                    }
                }.font(.system(size: compact ? 11 : 12)).foregroundStyle(.secondary).lineLimit(1)
            }
            if !compact {
                Menu { VideoMenu(video: video) } label: {
                    Image(systemName: "ellipsis").font(.system(size: 14, weight: .medium)).frame(width: 20, height: 18)
                }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().foregroundStyle(.secondary)
                    .accessibilityLabel("更多操作")
            }
        }
    }
    var body: some View {
        Group {
            if horizontal || compact {
                HStack(alignment: compact ? .center : .top, spacing: compact ? 10 : 16) {
                    Thumbnail(video: video, small: compact).frame(width: compact ? 109 : 190)
                    detail.padding(.top, compact ? 0 : 6)
                }
            } else {
                VStack(alignment: .leading, spacing: 11) {
                    Thumbnail(video: video)
                    detail
                }
            }
        }.contextMenu { VideoMenu(video: video) }
    }
}

struct Gallery: View {
    @EnvironmentObject private var session: Session
    let videos: [Video]
    var body: some View {
        if session.collection.listMode {
            LazyVStack(alignment: .leading, spacing: 16) {
                ForEach(videos) { Tile(video: $0, horizontal: true) }
            }
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 237, maximum: 430), spacing: 19, alignment: .top)], alignment: .leading, spacing: 24) {
                ForEach(videos) { Tile(video: $0) }
            }
        }
    }
}

struct EmptyPage<Actions: View>: View {
    var icon: String
    var title: String
    var subtitle: String
    @ViewBuilder var actions: () -> Actions
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 36, weight: .light)).foregroundStyle(.secondary)
            Text(title).font(.title3.bold())
            Text(subtitle).font(.body).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).frame(maxWidth: 440).fixedSize(horizontal: false, vertical: true)
            HStack { actions() }.padding(.top, 4)
        }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(30)
    }
}
