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
        .target(
            name: "CCleanerFFI",
            path: "Sources/CCleanerFFI",
            publicHeadersPath: "include"
        ),
        .executableTarget(
            name: "BrushCleanerMac",
            dependencies: ["CCleanerFFI"],
            path: "Sources",
            exclude: ["CCleanerFFI"],
            resources: [
                .process("Resources")
            ],
            linkerSettings: [
                .unsafeFlags([
                    "-LLibs",
                    "-lcleaner_ffi"
                ]),
                .linkedFramework("CoreServices"),
                .linkedFramework("Foundation"),
                .linkedFramework("AppKit"),
                .linkedFramework("ServiceManagement")
            ]
        ),
    ]
)
