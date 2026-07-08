// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "SpotiLyric",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "SpotiLyric", targets: ["SpotiLyric"])
    ],
    targets: [
        .executableTarget(
            name: "SpotiLyric",
            path: "Sources/SpotiLyric"
        ),
        .testTarget(
            name: "SpotiLyricTests",
            dependencies: ["SpotiLyric"],
            path: "Tests/SpotiLyricTests"
        )
    ]
)
