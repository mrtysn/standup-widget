// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "StandupWidget",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "StandupWidget",
            path: "Sources/StandupWidget"
        )
    ]
)
