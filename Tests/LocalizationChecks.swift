import Foundation

extension Checks {
    static func checkLocalizations() throws {
        let app = URL(filePath: "Sources/MacTube", directoryHint: .isDirectory)
        let resources = app.appending(path: "Resources")
        let fm = FileManager.default
        let folders = try fm.contentsOfDirectory(at: resources, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "lproj" }
        let locales = Set(folders.map { $0.deletingPathExtension().lastPathComponent })
        expect(locales.isSuperset(of: ["en", "zh-Hans", "zh-Hant", "ja", "ko", "es"]), "shipped languages")

        let pattern = try NSRegularExpression(pattern: #"tr\("([^"]+)"\)"#)
        var keys = Set<String>()
        for file in try fm.contentsOfDirectory(at: app, includingPropertiesForKeys: nil) where file.pathExtension == "swift" {
            let source = try String(contentsOf: file, encoding: .utf8) as NSString
            for match in pattern.matches(in: source as String, range: NSRange(location: 0, length: source.length)) {
                keys.insert(source.substring(with: match.range(at: 1)))
            }
        }
        expect(keys.contains("Settings") && keys.contains("Subscriptions"), "localized UI keys")
        for folder in folders {
            for name in ["Localizable", "InfoPlist"] {
                let location = folder.appending(path: "\(name).strings")
                let data = try Data(contentsOf: location)
                let entries = try PropertyListSerialization.propertyList(from: data, format: nil) as! [String: String]
                let required = name == "InfoPlist" ? Set(["NSMicrophoneUsageDescription"]) : keys
                let mismatch = required.symmetricDifference(entries.keys)
                expect(mismatch.isEmpty, "\(location.path) key mismatch: \(mismatch)")
                expect(entries.values.allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty },
                       "\(location.path) empty translations")
            }
        }
    }
}
