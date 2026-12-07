// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "NotasAdhesivas",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "NotasAdhesivas",
            path: "Sources/NotasAdhesivas"
        )
    ]
)
