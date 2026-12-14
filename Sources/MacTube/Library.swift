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
                Text(tr("Local Library")).font(.title2.bold())
                Spacer()
                Button(tr("Done")) { dismiss() }.keyboardShortcut(.defaultAction)
            }
            Text(tr("This archive is from an earlier version of MacTube. Find new saves and history on YouTube."))
                .foregroundStyle(.secondary)
            if let archive {
                List {
                    Section(tr("Favorites")) {
                        ForEach(archive.favorites, id: \.id) { row($0.title, $0.author, $0.url()) }
                    }
                    Section(tr("Watch Later")) {
                        ForEach(archive.later, id: \.id) { row($0.title, $0.author, $0.url()) }
                    }
                    Section(tr("History")) {
                        ForEach(archive.history, id: \.video.id) { item in
                            let time = archive.trackHistory && archive.resumePlayback ? item.resume : 0
                            row(item.video.title, item.video.author, item.video.url(at: time))
                        }
                    }
                    Section(tr("Pinned Channels")) {
                        ForEach(archive.channels, id: \.id) { row($0.title, $0.id, YouTube.channel($0.id)) }
                    }
                    Section(tr("Search History")) {
                        ForEach(archive.searches, id: \.self) { row($0, "", YouTube.search($0)) }
                    }
                }
            } else {
                ContentUnavailableView(failed ? tr("Couldn’t read the old library") : tr("No local archive found"), systemImage: "books.vertical")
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
