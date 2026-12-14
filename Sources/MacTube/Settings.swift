import SwiftUI
import Security

struct SettingsSheet: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss
    @AppStorage("nativeSearch") private var legacyKey = false
    @State private var keyError = false
    @State private var removing = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(tr("Settings")).font(.title2.bold())
                Spacer()
                Button(tr("Done")) { dismiss() }.keyboardShortcut(.defaultAction)
            }.padding(.horizontal, 20).padding(.vertical, 14)
            Divider()
            Form {
                Section(tr("Website")) {
                    HStack {
                        Stepper(value: $session.zoom, in: 50...200, step: 10) {
                            Text(tr("Page zoom")) + Text(verbatim: "   \(session.zoom)%")
                        }
                        Button(tr("Reset")) { session.zoom = 100 }.disabled(session.zoom == 100)
                    }
                    Text(tr("Sign in on YouTube. MacTube keeps its own website data, separate from your browser."))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Section(tr("Language")) {
                    Text(tr("Change the app language in System Settings → General → Language & Region. Choose the website language on YouTube."))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if legacyKey {
                    Section(tr("Previous versions")) {
                        Button(tr("Remove old search API key…")) { removing = true }
                        if keyError { Text(tr("Check your Keychain permissions and try again.")).foregroundStyle(.red) }
                    }
                }
            }.formStyle(.grouped)
        }.frame(width: 510, height: legacyKey ? 510 : 395)
            .confirmationDialog(tr("Remove the old search key from Keychain?"), isPresented: $removing, titleVisibility: .visible) {
                Button(tr("Remove"), role: .destructive) { removeKey() }
                Button(tr("Cancel"), role: .cancel) {}
            }
    }

    // Only used on explicit request by users of the first preview.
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
