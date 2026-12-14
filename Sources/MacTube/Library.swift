import SwiftUI

// Read the preview's archive only when requested. Never merge local activity
// into the active YouTube account or overwrite the original library file.
struct LocalLibrary: Decodable {
    struct Video: Decodable {
        let id: String
        let title: String
        let author: String

        func url(at seconds: Int = 0) -> URL? {
            guard YouTube.isVideoID(id) else { return nil }
            var items = [URLQueryItem(name: "v", value: id)]
            if seconds > 0 { items.append(.init(name: "t", value: "\(seconds)s")) }
            return YouTube.home.appendingPathComponent("watch").appending(queryItems: items)
        }
    }
    struct Watched: Decodable {
        let video: Video
        let seconds: Int
        let duration: Int
        var resume: Int {
            guard seconds >= 5, duration > seconds, duration - seconds > 10 else { return 0 }
            return seconds
        }
    }
    struct Channel: Decodable {
        let id: String
        let title: String
    }
    let favorites: [Video]
    let later: [Video]
    let history: [Watched]
    let channels: [Channel]
    let searches: [String]
    let resumePlayback: Bool
    let trackHistory: Bool

    static func load(from url: URL = URL.applicationSupportDirectory.appendingPathComponent("MacTube/library.json")) throws -> Self? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}

struct LibrarySheet: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var archive: LocalLibrary?
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("本机资料库").font(.title2.bold())
                Spacer()
                Button("完成") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            Text("这里保留了旧版 MacTube 的本机内容。新的收藏和记录请在 YouTube 中查看。")
                .foregroundStyle(.secondary)
            if let archive {
                List {
                    Section("我的收藏") {
                        ForEach(archive.favorites, id: \.id) { row($0.title, $0.author, $0.url()) }
                    }
                    Section("稍后观看") {
                        ForEach(archive.later, id: \.id) { row($0.title, $0.author, $0.url()) }
                    }
                    Section("观看记录") {
                        ForEach(archive.history, id: \.video.id) { item in
                            let time = archive.trackHistory && archive.resumePlayback ? item.resume : 0
                            row(item.video.title, item.video.author, item.video.url(at: time))
                        }
                    }
                    Section("固定频道") {
                        ForEach(archive.channels, id: \.id) { row($0.title, $0.id, YouTube.channel($0.id)) }
                    }
                    Section("搜索记录") {
                        ForEach(archive.searches, id: \.self) { row($0, "", YouTube.search($0)) }
                    }
                }
            } else {
                ContentUnavailableView(failed ? "无法读取旧版资料库" : "没有旧版本机资料", systemImage: "books.vertical")
            }
        }.padding(20).frame(width: 550, height: 430)
            .onAppear {
                do { archive = try LocalLibrary.load() }
                catch { failed = true }
            }
    }

    @ViewBuilder
    private func row(_ title: String, _ detail: String, _ target: URL?) -> some View {
        if let target {
            Button { session.open(target) } label: {
                HStack {
                    Text(title).lineLimit(1)
                    Spacer()
                    Text(detail).foregroundStyle(.secondary).lineLimit(1)
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                }.padding(.vertical, 4).contentShape(Rectangle())
            }.buttonStyle(.plain)
        }
    }
}
