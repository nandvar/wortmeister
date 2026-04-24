// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Wortmeister",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Wortmeister",
            path: "Sources/Wortmeister"
        )
    ]
)
