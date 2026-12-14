// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacTube",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "MacTube", targets: ["MacTube"])],
    targets: [
        .executableTarget(
            name: "MacTube",
            path: "Sources/MacTube"
        )
    ]
)
