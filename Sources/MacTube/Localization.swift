import Foundation

// The standalone app uses its main bundle. SwiftPM generates a resource
// bundle for the executable target instead. Use English keys as a fallback.
func tr(_ key: String) -> String {
    #if SWIFT_PACKAGE
    let bundle = Bundle.module
    #else
    let bundle = Bundle.main
    #endif
    return bundle.localizedString(forKey: key, value: key, table: nil)
}
