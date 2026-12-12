// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacTube",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "MacTube", targets: ["MacTube"])],
    targets: [
        .executableTarget(
            name: "MacTube",
            path: ".",
            exclude: ["Scripts", "Tests", "Docs", "Info.plist", "build.sh", "test.sh", "release.sh", "README.md"],
            sources: ["Sources/MacTube"],
            resources: [.copy("Resources/Artwork")]
        )
    ]
)
