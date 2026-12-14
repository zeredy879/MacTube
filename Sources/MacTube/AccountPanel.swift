import SwiftUI

private enum Console {
    static let youtube = URL(string: "https://console.cloud.google.com/apis/library/youtube.googleapis.com")!
    static let audience = URL(string: "https://console.cloud.google.com/auth/audience")!
    static let scopes = URL(string: "https://console.cloud.google.com/auth/scopes")!
    static let clients = URL(string: "https://console.cloud.google.com/auth/clients")!
    static let permissions = URL(string: "https://myaccount.google.com/connections")!
}

struct AccountPanel: View {
    @EnvironmentObject private var account: YouTubeAccount
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var list: AccountList
    @State private var confirmRemoval = false

    init(list: AccountList) { _list = State(initialValue: list) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AccountImage(url: account.profile?.image, icon: "person.crop.circle", round: true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(account.profile?.title ?? (account.connected ? "我的 YouTube" : "连接 YouTube 账号"))
                        .font(.title2.bold()).lineLimit(1)
                    if let handle = account.profile?.subtitle, !handle.isEmpty {
                        Text(handle).foregroundStyle(.secondary)
                    } else {
                        Text(account.connected ? "已授权 MacTube 读取 YouTube 数据" : "使用默认浏览器完成 Google 授权")
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if account.configured && account.phase == .idle {
                    Menu {
                        if account.connected {
                            Button("退出 MacTube 账号") { account.signOut() }
                            Link("在 Google 管理授权", destination: Console.permissions)
                        } else {
                            Button("更换客户端 JSON…") { account.importClient() }
                        }
                        Button("移除本机配置…", role: .destructive) { confirmRemoval = true }
                    } label: { Image(systemName: "ellipsis.circle").font(.title3) }
                    .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                    .accessibilityLabel("管理账号")
                }
                Button(account.phase == .idle ? "完成" : "取消登录") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }.padding(.horizontal, 22).padding(.vertical, 17)
            Divider()
            if let error = account.error { AccountMessage(error: error).padding(.horizontal, 22).padding(.top, 12) }
            if account.phase != .idle {
                VStack(spacing: 15) {
                    ProgressView()
                    Text(account.phase == .browser ? "请在默认浏览器中选择账号并允许访问" : "正在连接 YouTube…")
                        .font(.headline)
                    if account.phase == .browser {
                        Text("授权完成后会自动返回 MacTube。").foregroundStyle(.secondary)
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if account.connected {
                accountContent.id(account.accountID)
            } else if account.configured {
                VStack(spacing: 18) {
                    Image(systemName: "person.crop.circle.badge.checkmark").font(.system(size: 44))
                        .foregroundStyle(.secondary)
                    Text("已配置 Google 登录").font(.title2.bold())
                    Text("在浏览器中选择 Google 账号，允许 MacTube 查看你的 YouTube 频道、订阅和播放列表。")
                        .multilineTextAlignment(.center).frame(maxWidth: 365)
                    Button("在默认浏览器中登录") { account.signIn() }
                        .buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
                    if account.error == .declined { Link("检查测试用户名单", destination: Console.audience) }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                setup
            }
            Divider()
            HStack(spacing: 8) {
                Image(systemName: "info.circle")
                Text("授权用于 MacTube 的账号面板。YouTube 网页使用独立会话。")
                Spacer()
                if session.canShare, let url = session.current {
                    Link("在浏览器查看此页", destination: url)
                }
            }.font(.callout).foregroundStyle(.secondary).padding(.horizontal, 20).padding(.vertical, 13)
        }
        .frame(width: 590, height: 505)
        .onDisappear { account.cancelSignIn() }
        .confirmationDialog("移除本机的 OAuth 配置并退出账号？", isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button("移除配置", role: .destructive) { account.signOut(removeClient: true) }
            Button("取消", role: .cancel) {}
        } message: {
            Text("下次登录需要重新导入 JSON。你也可以在 Google 账号中撤销授权。")
        }
    }

    private var setup: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("首次登录前，请在同一个 Google Cloud 项目中完成以下配置。")
                    .fixedSize(horizontal: false, vertical: true)
                step(1, "启用 YouTube Data API v3", "选择或创建项目，点击“启用”。", Console.youtube)
                step(2, "设置 Google 授权受众", "按提示填写应用名称和联系邮箱。个人项目选“外部”，在“测试用户”中添加自己的 Google 账号。", Console.audience)
                step(3, "添加 YouTube 只读权限", "在“数据访问权限”中点击“添加或移除范围”，选择 youtube.readonly 并保存。", Console.scopes)
                step(4, "创建并下载 OAuth 客户端", "创建客户端时选择“桌面应用”，下载 JSON 文件。", Console.clients)
                Divider()
                HStack(spacing: 12) {
                    Button("导入客户端 JSON…") { account.importClient() }
                        .buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction)
                    Text("客户端配置和刷新令牌保存在本机钥匙串。")
                        .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }.padding(.horizontal, 24).padding(.vertical, 16)
        }
    }

    private func step(_ number: Int, _ title: String, _ text: String, _ url: URL) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(String(number)).font(.callout.bold()).frame(width: 24, height: 24)
                .background(Color.primary.opacity(0.07), in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Link(destination: url) {
                    HStack(spacing: 4) {
                        Text(title).font(.headline)
                        Image(systemName: "arrow.up.right").font(.caption)
                    }
                }
                Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var accountContent: some View {
        VStack(spacing: 0) {
            if account.sessionOnly {
                Text("Google 本次未返回刷新令牌，授权仅在当前会话有效。").font(.caption).padding(.top, 8)
            }
            if let issue = account.profileError {
                AccountMessage(error: issue) { Task { await account.loadProfile() } }
                    .padding(.horizontal, 20).padding(.top, 10)
            }
            if case .videos = list {
                HStack {
                    Button("播放列表", systemImage: "chevron.left") { list = .playlists }
                    Text(list.title).font(.headline).lineLimit(1)
                    Spacer()
                }.padding(.horizontal, 20).frame(height: 54)
            } else {
                Picker("内容", selection: $list) {
                    Text("订阅频道").tag(AccountList.subscriptions)
                    Text("播放列表").tag(AccountList.playlists)
                }.labelsHidden().pickerStyle(.segmented).frame(width: 260, height: 54)
            }
            AccountRows(list: list) { id, title in list = .videos(id, title) }.id(list)
        }
    }
}

private struct AccountMessage: View {
    let error: AccountError
    var retry: (() -> Void)?
    init(error: AccountError, retry: (() -> Void)? = nil) {
        self.error = error
        self.retry = retry
    }
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
            Text(error.localizedDescription).fixedSize(horizontal: false, vertical: true)
            Spacer()
            if error == .apiDisabled { Link("启用 API", destination: Console.youtube) }
            if let retry { Button("重试", action: retry) }
        }.font(.callout)
    }
}

private struct AccountImage: View {
    let url: URL?
    let icon: String
    let round: Bool
    var body: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else {
                ZStack {
                    Color.primary.opacity(0.06)
                    Image(systemName: icon).font(.title2).foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: round ? 38 : 76, height: round ? 38 : 43)
        .clipShape(RoundedRectangle(cornerRadius: round ? 19 : 6))
    }
}

private struct AccountRows: View {
    @EnvironmentObject private var session: Session
    @EnvironmentObject private var account: YouTubeAccount
    let list: AccountList
    let selectPlaylist: (String, String) -> Void
    @State private var entries: [YouTubeItem] = []
    @State private var next: String?
    @State private var loading = true
    @State private var error: AccountError?
    @State private var request = UUID()

    var body: some View {
        VStack(spacing: 0) {
            if entries.isEmpty {
                if loading {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if error == nil {
                    ContentUnavailableView(list == .playlists ? "还没有创建播放列表" :
                                            list == .subscriptions ? "尚未订阅频道" : "播放列表为空",
                                           systemImage: "rectangle.stack")
                } else {
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(entries) { item in
                            Button { choose(item) } label: {
                                HStack(spacing: 12) {
                                    AccountImage(url: item.image, icon: list == .subscriptions ? "person" : "play.rectangle",
                                                 round: list == .subscriptions)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.title).font(.body.weight(.medium)).lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                        if !item.subtitle.isEmpty {
                                            Text(item.subtitle).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: list == .playlists ? "chevron.right" : "arrow.up.right")
                                        .foregroundStyle(.tertiary)
                                }.padding(.horizontal, 10).padding(.vertical, 6).contentShape(Rectangle())
                            }.buttonStyle(.plain).disabled(item.destination == .unavailable)
                        }
                        if loading { ProgressView().controlSize(.small).padding(8) }
                        else if next != nil && error == nil {
                            Button("加载更多") { request = UUID() }.padding(8)
                        }
                    }.padding(.horizontal, 12)
                }
            }
            if let error {
                AccountMessage(error: error) { request = UUID() }.padding(.horizontal, 20).padding(.vertical, 14)
                if entries.isEmpty { Spacer() }
            } else if !loading {
                HStack {
                    Text("已载入 \(entries.count) 项").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("刷新", systemImage: "arrow.clockwise") {
                        entries = []
                        next = nil
                        request = UUID()
                    }.buttonStyle(.plain).font(.callout)
                }.padding(.horizontal, 22).padding(.vertical, 10)
            }
        }.task(id: request) { await load() }
    }

    private func choose(_ item: YouTubeItem) {
        switch item.destination {
        case .playlist(let id): selectPlaylist(id, item.title)
        case .channel(let url), .video(let url): session.open(url)
        case .unavailable: break
        }
    }

    private func load() async {
        loading = true
        error = nil
        defer { if !Task.isCancelled { loading = false } }
        do {
            let result = try await account.fetch(list, page: next)
            try Task.checkCancellation()
            var seen = Set(entries.map(\.id))
            entries.append(contentsOf: result.items.filter { seen.insert($0.id).inserted })
            next = next == result.next ? nil : result.next
        } catch {
            if !Task.isCancelled { self.error = error as? AccountError ?? .network }
        }
    }
}
