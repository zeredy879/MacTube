import Foundation

@main
struct Checks {
    static var count = 0

    static func expect(_ expr: @autoclosure () -> Bool, _ name: String, line: Int = #line) {
        guard expr() else { fatalError("Test \(name) failed on line \(line)") }
        count += 1
    }

    @MainActor static func main() throws {
        let id = "aqz-KE-bpKQ"
        let watch = "https://www.youtube.com/watch?v=" + id
        let playlist = watch + "&list=PL123&index=3&t=1m30s"
        expect(YouTube.home.absoluteString == "https://www.youtube.com/", "official homepage")
        expect(YouTube.subscriptions.path == "/feed/subscriptions", "subscriptions")
        expect(YouTube.later.absoluteString == "https://www.youtube.com/playlist?list=WL", "watch later")
        expect(YouTube.liked.absoluteString == "https://www.youtube.com/playlist?list=LL", "liked")
        expect(YouTube.history.path == "/feed/history", "history")
        expect(YouTube.playlists.path == "/feed/playlists", "playlists")

        for address in [
            watch, playlist, watch + "#t=2m", "https://m.youtube.com/shorts/\(id)?si=abc",
            "https://www.youtube.com/live/\(id)?t=45", "https://www.youtube.com/@example/videos",
            "https://www.youtube.com/playlist?list=PL123", "https://music.youtube.com/watch?v=\(id)"
        ] {
            expect(YouTube.destination("  \(address)\n")?.absoluteString == address, "keep page \(address)")
        }
        expect(YouTube.url("www.youtube.com/watch?v=\(id)")?.absoluteString == watch, "no scheme")
        expect(YouTube.url("http://www.youtube.com/watch?v=\(id)")?.absoluteString == watch, "upgrade http")
        expect(YouTube.url("https://youtu.be/\(id)?list=PL123&index=3&t=1m30s")?.absoluteString == playlist, "short link context")
        expect(YouTube.url("https://www.youtube-nocookie.com/embed/\(id)?start=61")?.absoluteString == watch + "&t=61", "embed to watch")
        expect(YouTube.url("https://youtu.be/\(id)?v=xxxxxxxxxxx&t=5")?.absoluteString == watch + "&t=5", "single video ID")
        expect(YouTube.destination("  C++ & Swift ")?.absoluteString == "https://www.youtube.com/results?search_query=C%2B%2B%20%26%20Swift", "search encoding")
        expect(YouTube.destination("  ") == nil, "empty input")
        expect(YouTube.destination("@test_user")?.path == "/@test_user", "channel handle")
        expect(YouTube.destination("UCYO_jab_esuFRV4b17AJtAw")?.path == "/channel/UCYO_jab_esuFRV4b17AJtAw", "channel ID")
        expect(YouTube.channel("@bad/path") == nil, "invalid handle")

        func deepLink(_ input: String) -> URL? {
            let scheme = URL(string: "mactube://open")!.appending(queryItems: [.init(name: "url", value: input)])
            return YouTube.deepLink(scheme)
        }
        expect(deepLink(playlist)?.absoluteString == playlist, "playlist deep link")
        expect(deepLink("https://youtu.be/\(id)?t=12")?.absoluteString == watch + "&t=12", "short deep link")
        for path in ["signin", "logout", "redirect", "account"] {
            let url = YouTube.home.appendingPathComponent(path)
            expect(!YouTube.isShareable(url) && deepLink(url.absoluteString) == nil, "private route \(path)")
        }
        expect(YouTube.deepLink(URL(string: "mactube://other?url=youtube.com")!) == nil, "wrong action")
        for input in [
            "https://youtube.com.example.org/watch?v=\(id)", "https://evil.test@youtube.com/",
            "https://youtube.com@evil.test/", "https://youtube.com:9999/", "https://accounts.google.com/",
            "https://youtu.be/bad", watch + "%27", "https://www.youtube.com/watch?v=invalid",
            "file:///private/tmp/test", "javascript:alert(1)", "https://example.org/"
        ] {
            expect(YouTube.url(input) == nil && deepLink(input) == nil, "reject untrusted input \(input)")
        }

        for address in [
            "https://www.youtube.com/", "https://consent.youtube.com/", "https://consent.google.com/", playlist
        ] {
            let target = URL(string: address)!
            expect(YouTube.navigation(to: target, clicked: true) == .inApp, "in-app link \(address)")
            expect(YouTube.navigation(to: target, clicked: false) == .inApp, "in-app redirect or form \(address)")
        }
        for address in ["https://accounts.google.com/ServiceLogin?service=youtube",
                        "https://accounts.google.com/v3/signin/identifier", "https://accounts.youtube.com/SetSID",
                        "https://www.youtube.com/signin?action_handle_signin=true", "https://youtube.com/signin_prompt",
                        "https://m.youtube.com/login"] {
            let target = URL(string: address)!
            expect(YouTube.navigation(to: target, clicked: true) == .inApp, "login link stays in WebKit")
            expect(YouTube.navigation(to: target, clicked: false) == .inApp, "forms and redirects stay in WebKit")
            expect(!YouTube.isShareable(target) && deepLink(address) == nil, "private auth pages")
        }
        let external = URL(string: "https://example.com/")!
        expect(YouTube.navigation(to: external, clicked: true) == .external, "external click")
        expect(YouTube.navigation(to: external, clicked: false) == .cancel, "no external auto redirect")
        for text in ["https://accounts.google.com.example.org", "https://accounts.google.com@evil.test",
                     "https://accounts.google.com:9999", "http://accounts.google.com", "file:///foo",
                     "javascript:alert(1)", "mactube://open", "data:text/plain,hello"] {
            let target = URL(string: text)!
            expect(YouTube.navigation(to: target, clicked: false) == .cancel, "block redirect \(text)")
            expect(YouTube.navigation(to: target, clicked: true) != .inApp, "untrusted origin \(text)")
        }

        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("state.json")
        let missing = try LocalLibrary.load(from: file)
        expect(missing == nil, "no pre-filled library")
        let video = #"{"id":"aqz-KE-bpKQ","title":"Test","author":"Alice","topic":"Example"}"#
        let data = Data("""
        {"favorites":[\(video)],"later":[],"history":[{"video":\(video),"seconds":12,"duration":120,"updated":10}],
        "channels":[{"id":"@example","title":"Example"}],"trackHistory":true,"resumePlayback":true,
        "searches":["test"],"appearance":"system","listMode":false}
        """.utf8)
        try data.write(to: file)
        let library = try LocalLibrary.load(from: file)!
        expect(library.favorites.first?.url()?.absoluteString == watch, "open old favorites")
        expect(library.channels.first?.id == "@example" && library.searches == ["test"], "legacy archive")
        let item = library.history[0]
        expect(item.video.url(at: item.resume)?.absoluteString == watch + "&t=12s", "resume old history")
        expect(LocalLibrary.Watched(video: item.video, seconds: 118, duration: 120).resume == 0, "completed video")
        expect(LocalLibrary.Watched(video: item.video, seconds: 15, duration: 0).resume == 0, "live video")
        let unchanged = try Data(contentsOf: file)
        expect(unchanged == data, "archive remains untouched")
        try checkLocalizations()
        print("Passed \(count) checks")
    }
}
