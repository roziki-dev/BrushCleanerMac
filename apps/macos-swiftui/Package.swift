// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BrushCleanerMac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "BrushCleanerMac",
            targets: ["BrushCleanerMac"]
        ),
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "BrushCleanerMac",
            dependencies: [],
            path: "Sources"
        ),
    ]
)
