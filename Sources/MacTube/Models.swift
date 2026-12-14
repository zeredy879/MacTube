import Foundation

enum YouTube {
    static let home = URL(string: "https://www.youtube.com/")!
    static let subscriptions = home.appendingPathComponent("feed/subscriptions")
    static let later = home.appendingPathComponent("playlist").appending(queryItems: [.init(name: "list", value: "WL")])
    static let liked = home.appendingPathComponent("playlist").appending(queryItems: [.init(name: "list", value: "LL")])
    static let history = home.appendingPathComponent("feed/history")
    static let playlists = home.appendingPathComponent("feed/playlists")

    private static let sites: Set<String> = [
        "youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com", "studio.youtube.com",
        "youtu.be", "www.youtu.be", "www.youtube-nocookie.com", "youtube-nocookie.com"
    ]
    private static let signInSites: Set<String> = ["accounts.google.com", "accounts.youtube.com"]
    private static let consentSites: Set<String> = ["consent.google.com", "consent.youtube.com"]

    private static func secureHost(_ url: URL) -> String? {
        guard url.scheme?.lowercased() == "https", url.user == nil, url.password == nil,
              url.port == nil || url.port == 443 else { return nil }
        return url.host?.lowercased()
    }

    static func isSite(_ url: URL) -> Bool {
        guard let host = secureHost(url) else { return false }
        return sites.contains(host)
    }

    static func isSignIn(_ url: URL) -> Bool {
        guard let host = secureHost(url) else { return false }
        if signInSites.contains(host) { return true }
        guard sites.contains(host), let path = url.pathComponents.dropFirst().first else { return false }
        return ["signin", "signin_prompt", "login"].contains(path.lowercased())
    }

    // Keep account transitions out of copied links and mactube:// inputs.
    static func isShareable(_ url: URL) -> Bool {
        guard isSite(url), !isSignIn(url) else { return false }
        let page = url.pathComponents.dropFirst().first?.lowercased() ?? ""
        return !["logout", "redirect", "account", "oops"].contains(page)
    }

    enum Navigation { case inApp, external, cancel }

    // Keep Google's sign-in and consent redirects in the same WebKit session.
    // Only a user-activated link may hand off to another browser.
    static func navigation(to url: URL, clicked: Bool) -> Navigation {
        guard let host = secureHost(url), !host.isEmpty else { return .cancel }
        if sites.contains(host) || signInSites.contains(host) || consentSites.contains(host) { return .inApp }
        return clicked ? .external : .cancel
    }

    // External input is restricted to YouTube. Preserve lists, Shorts, time
    // stamps and channel subpages instead of reducing every URL to a video ID.
    static func url(_ input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.contains(where: { $0.isWhitespace }) else { return nil }
        let value = text.contains("://") ? text : "https://" + text
        guard var parts = URLComponents(string: value), ["http", "https"].contains(parts.scheme?.lowercased()),
              parts.port == nil else { return nil }
        parts.scheme = "https"
        guard let url = parts.url, isShareable(url) else { return nil }

        let path = url.pathComponents.dropFirst()
        let short = ["youtu.be", "www.youtu.be"].contains(url.host?.lowercased())
        let embed = path.first == "embed" || path.first == "v"
        if short || embed {
            guard let id = short ? path.first : path.dropFirst().first, isVideoID(id) else { return nil }
            parts.host = home.host
            parts.path = "/watch"
            var items = (parts.queryItems ?? []).filter { $0.name != "v" }
            if !items.contains(where: { $0.name == "t" }), let index = items.firstIndex(where: { $0.name == "start" }) {
                items[index].name = "t"
            }
            parts.queryItems = [URLQueryItem(name: "v", value: id)] + items
            return parts.url
        }
        if path.first == "watch" {
            guard let id = parts.queryItems?.first(where: { $0.name == "v" })?.value, isVideoID(id) else { return nil }
        }
        return url
    }

    static func deepLink(_ url: URL) -> URL? {
        guard url.scheme == "mactube", url.host == "open",
              let text = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "url" })?.value
        else { return nil }
        return self.url(text)
    }

    static func isVideoID(_ s: String) -> Bool {
        s.utf8.count == 11 && s.range(of: #"^[a-zA-Z0-9_-]{11}$"#, options: .regularExpression) != nil
    }

    static func channel(_ id: String) -> URL? {
        if id.utf8.count == 24, id.range(of: #"^UC[a-zA-Z0-9_-]{22}$"#, options: .regularExpression) != nil {
            return home.appendingPathComponent("channel").appendingPathComponent(id)
        }
        guard id.hasPrefix("@"), (2...80).contains(id.count),
              id.dropFirst().allSatisfy({ $0.isLetter || $0.isNumber || "-._·".contains($0) }) else { return nil }
        return home.appendingPathComponent(id)
    }

    static func search(_ term: String) -> URL {
        let url = home.appendingPathComponent("results").appending(queryItems: [.init(name: "search_query", value: term)])
        return URL(string: url.absoluteString.replacingOccurrences(of: "+", with: "%2B")) ?? url
    }

    static func destination(_ input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if let link = url(text) ?? channel(text) { return link }
        guard !text.isEmpty, !text.contains("://") else { return nil }
        return search(text)
    }
}
