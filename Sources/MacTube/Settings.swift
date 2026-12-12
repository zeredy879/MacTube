import SwiftUI

struct SettingsSheet: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "MacTubeReleaseVersion") as? String ?? "Dev"
    }
    @EnvironmentObject var session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var key = ""
    @State private var error = false
    @State private var clear = false
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("设置").font(.title2.bold())
                Spacer()
                Button("完成") { dismiss() }.keyboardShortcut(.defaultAction)
            }.padding(.horizontal, 20).padding(.vertical, 14)
            Divider()
            Form {
                Section {
                    Picker("外观", selection: $session.collection.appearance) {
                        Text("跟随系统").tag("system")
                        Text("浅色").tag("light")
                        Text("深色").tag("dark")
                    }.pickerStyle(.segmented)
                    Toggle("从上次观看的位置继续播放", isOn: $session.collection.resumePlayback)
                        .disabled(!session.collection.trackHistory)
                }
                Section {
                    Toggle("在这台 Mac 上记录观看和搜索历史", isOn: $session.collection.trackHistory)
                    HStack {
                        Text("本机记录")
                        Spacer()
                        Button("清除搜索记录") { session.collection.searches.removeAll() }.disabled(session.collection.searches.isEmpty)
                        Button("清除观看记录") { clear = true }.disabled(session.collection.history.isEmpty)
                    }
                } footer: { Text("收藏、频道和播放进度仅保存在本机。此开关不影响 YouTube 网页自身的记录。") }
                Section {
                    HStack {
                        Text(session.apiEnabled ? "当前使用原生搜索" : "当前使用 YouTube 网页搜索")
                        Spacer()
                        if session.apiEnabled { Button("移除密钥") { error = !session.saveKey("") } }
                    }
                    HStack {
                        SecureField("YouTube Data API v3 密钥（可选）", text: $key)
                        Button("保存") {
                            error = !session.saveKey(key.trimmingCharacters(in: .whitespacesAndNewlines))
                            if !error { key = "" }
                        }.disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    if error { Text("钥匙串操作失败，请检查访问权限。").foregroundStyle(.red) }
                } header: { Text("YouTube 搜索") } footer: { Text("无需密钥即可搜索。提供个人 API Key 后，搜索结果将以原生网格或列表显示，密钥保存在 macOS 钥匙串。") }
                Section {
                    HStack {
                        Text("MacTube \(version)  ·  独立第三方客户端").foregroundStyle(.secondary)
                        Spacer()
                        Link("YouTube 条款", destination: URL(string: "https://www.youtube.com/t/terms")!)
                        Link("隐私政策", destination: URL(string: "https://policies.google.com/privacy")!)
                    }.font(.caption)
                }
            }.formStyle(.grouped)
        }.frame(width: 510, height: 530).confirmationDialog("清空观看记录和播放进度？", isPresented: $clear, titleVisibility: .visible) {
            Button("清空", role: .destructive) { session.collection.history.removeAll() }
            Button("取消", role: .cancel) {}
        }
    }
}

struct AddChannelSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var session: Session
    @State private var input = ""
    @State private var name = ""
    private var id: String? { YouTube.channelID(input) }
    private var duplicate: Bool { session.collection.channels.contains { $0.id == id } }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("固定频道").font(.title2.bold())
            TextField("频道链接、@用户名或 UC 开头的频道 ID", text: $input)
            TextField("显示名称（可选）", text: $name)
            Text("使用频道 ID 或 /channel/ 链接可在「频道动态」查看更新。@用户名会固定为 YouTube 频道快捷方式。")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if duplicate { Text("这个频道已在侧栏中。").foregroundStyle(.orange) }
            else if id == nil && !input.isEmpty { Text("无法识别频道，请检查输入内容。").foregroundStyle(.orange) }
            HStack {
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("固定") {
                    guard let id, !duplicate else { return }
                    let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    session.pin(.init(id: id, title: title.isEmpty ? id : title))
                    dismiss()
                }.disabled(id == nil || duplicate).keyboardShortcut(.defaultAction)
            }
        }.textFieldStyle(.roundedBorder).padding(24).frame(width: 430)
    }
}
