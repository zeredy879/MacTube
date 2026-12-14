import SwiftUI
import Security

struct SettingsSheet: View {
    @EnvironmentObject private var session: Session
    @EnvironmentObject private var account: YouTubeAccount
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nativeSearch") private var legacyKey = false
    @State private var keyError = false
    @State private var removing = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("设置").font(.title2.bold())
                Spacer()
                Button("完成") { dismiss() }.keyboardShortcut(.defaultAction)
            }.padding(.horizontal, 20).padding(.vertical, 14)
            Divider()
            Form {
                Section("网页") {
                    HStack {
                        Stepper("缩放  \(session.zoom)%", value: $session.zoom, in: 50...200, step: 10)
                        Button("还原") { session.zoom = 100 }.disabled(session.zoom == 100)
                    }
                }
                Section("YouTube 账号") {
                    HStack {
                        Text(account.profile?.title ?? (account.connected ? "已授权" : "未登录")).lineLimit(1)
                        Spacer()
                        Button(account.connected ? "管理账号…" : (account.configured ? "登录…" : "配置登录…")) {
                            session.showAccount()
                        }
                    }
                    Text("MacTube 通过默认浏览器授权，读取频道、订阅和播放列表。播放页与网页首页使用独立的网站会话。")
                        .foregroundStyle(.secondary)
                }
                if legacyKey {
                    Section("旧版搜索密钥") {
                        Text("新版直接使用 YouTube 搜索，不再使用钥匙串中的 API 密钥。")
                        Button("移除旧密钥…") { removing = true }
                        if keyError { Text("移除失败，请检查钥匙串访问权限。").foregroundStyle(.red) }
                    }
                }
            }.formStyle(.grouped)
        }.frame(width: 490, height: legacyKey ? 460 : 335)
            .confirmationDialog("从钥匙串移除旧版搜索密钥？", isPresented: $removing, titleVisibility: .visible) {
                Button("移除密钥", role: .destructive) { removeKey() }
                Button("取消", role: .cancel) {}
            }
    }

    private func removeKey() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "app.mactube.desktop.youtube",
            kSecAttrAccount as String: "data-api"
        ]
        let result = SecItemDelete(query as CFDictionary)
        if result == errSecSuccess || result == errSecItemNotFound { legacyKey = false }
        else { keyError = true }
    }
}
