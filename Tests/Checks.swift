import Foundation

@main
struct Checks {
    static var count = 0
    static func expect(_ expr: @autoclosure () -> Bool, _ name: String, line: Int = #line) {
        guard expr() else { fatalError("Test \(name) failed on line \(line)") }
        count += 1
    }

    @MainActor static func main() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("state.json")

        let test = "aqz-KE-bpKQ"
        let watch = "https://www.youtube.com/watch?v=" + test
        expect(YouTube.link(watch)?.id == test, "standard video")
        expect(YouTube.link("youtube.com/watch?v=\(test)&t=32s")?.start == 32, "URL without scheme")
        expect(YouTube.link("https://youtu.be/\(test)?t=1h2m3s")?.start == 3723, "short link")
        expect(YouTube.link("https://m.youtube.com/shorts/\(test)?si=anything")?.id == test, "shorts")
        expect(YouTube.link("https://youtube.com/live/\(test)?t=45")?.start == 45, "live")
        expect(YouTube.link("https://www.youtube-nocookie.com/embed/\(test)?start=61")?.start == 61, "embed")
        expect(YouTube.link(watch + "#t=10m")?.start == 600, "fragment")
        expect(YouTube.link("https://youtube.com.example.org/watch?v=\(test)") == nil, "untrusted host")
        expect(YouTube.link("https://youtube.com@evil.test/watch?v=\(test)") == nil, "user info")
        expect(YouTube.link("https://example.com/watch?v=\(test)") == nil, "external")
        expect(YouTube.link("https://youtu.be/bad") == nil, "too short")
        expect(YouTube.link(watch + "%27") == nil, "unsafe ID")
        expect(YouTube.parseTime(String(repeating: "9", count: 80)) == nil, "overflow")
        expect(YouTube.parseTime("8h-1s") == nil, "bad timestamp")
        expect(YouTube.link(YouTube.watch(test, at: 83).absoluteString) == VideoLink(id: test, start: 83), "URL round trip")
        expect(YouTube.search("C++ & Swift").absoluteString.contains("C%2B%2B%20%26%20Swift"), "encoded query")
        expect(YouTube.channelID("https://www.youtube.com/@test_user/videos") == "@test_user", "handle")
        expect(YouTube.channelID("https://example.com/@bad") == nil, "external channel")
        expect(YouTube.channelID("https://youtube.com/channel/UCYO_jab_esuFRV4b17AJtAw/videos") == "UCYO_jab_esuFRV4b17AJtAw", "channel link")
        expect(Catalog.channels.allSatisfy(\.hasFeed), "feed IDs")
        expect(Catalog.videos.allSatisfy { YouTube.isVideoID($0.id) }, "editorial IDs")
        for video in Catalog.videos {
            expect(FileManager.default.fileExists(atPath: "Resources/Artwork/\(video.artwork!).jpg"), "poster \(video.id)")
        }
        let video = Catalog.videos[0]
        var state = try CollectionState.load(from: file)
        state.toggle(video, in: \.later)
        state.toggle(video, in: \.favorites)
        expect(state.later.count == 1 && state.favorites.count == 1, "independent lists")
        state.toggle(video, in: \.later)
        expect(state.later.isEmpty, "toggle")
        state.record(video, seconds: 58, duration: 60)
        expect(state.history.first?.resume == 0, "nearly finished")
        state.record(video, seconds: 27, duration: 0)
        expect(state.history.first?.resume == 0, "live has no resume")
        state.record(video, seconds: 12, duration: 120)
        expect(state.history.count == 1 && state.history[0].resume == 12, "updated instead of duplicate")
        state.trackHistory = false
        state.record(video, seconds: 33, duration: 120)
        expect(state.history[0].seconds == 12, "paused history")
        state.trackHistory = true
        try state.save(to: file)
        let decoded = try CollectionState.load(from: file)
        expect(decoded.favorites == [video] && decoded.history == state.history, "persistence")
        let session = Session(file: file)
        session.play(video)
        expect(session.route == .watch(video, 12), "resume from disk")
        session.search(video.url.absoluteString + "&t=74")
        expect(session.route == .watch(video, 74), "explicit time overrides history")
        session.back()
        expect(session.route == .watch(video, 12) && session.canForward, "back")
        session.next()
        expect(session.route == .watch(video, 74), "forward")
        session.search("  swift ui  ")
        expect(session.route == .search("swift ui"), "trimmed search")
        let xml = """
        <feed xmlns:yt="http://www.youtube.com/xml/schemas/2015"><entry>
        <yt:videoId>\(test)</yt:videoId><title>Swift &amp; UI</title>
        <author><name>Alice</name></author><published>2024-01-01T00:00:00+00:00</published>
        </entry><entry><yt:videoId>broken</yt:videoId></entry></feed>
        """
        let feed = try ChannelFeed().read(Data(xml.utf8), channel: Catalog.channels[0])
        expect(feed.count == 1 && feed[0].title == "Swift & UI" && feed[0].published != nil, "Atom parsing")
        do {
            _ = try ChannelFeed().read(Data("<html/>".utf8), channel: Catalog.channels[1])
            fatalError("non-Atom document accepted")
        } catch { count += 1 }
        let data = Data(#"{"items":[{"id":{"videoId":"aqz-KE-bpKQ"},"snippet":{"title":"A &amp; B","channelTitle":"Example","channelId":"UCYO_jab_esuFRV4b17AJtAw","publishedAt":"2020-10-01T00:00:00Z"}}],"nextPageToken":"more"}"#.utf8)
        let page = try VideoService.decodeSearch(data)
        expect(page.videos[0].title == "A & B" && page.next == "more", "search parsing")
        expect(PlayerDocument.html(id: "bad'ID", start: -1).isEmpty, "reject invalid embed")
        let player = PlayerDocument.html(id: test, start: 42)
        expect(player.contains("start:42") && player.contains("origin:'https://") && player.contains("youtube.com/iframe_api"), "player configuration")
        print("Passed \(count) checks")
    }
}
