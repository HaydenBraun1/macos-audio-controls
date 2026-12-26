// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "macos-audio-controls",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "AudioControls", targets: ["AudioControls"])
    ],
    targets: [
        .executableTarget(
            name: "AudioControls",
            linkerSettings: [
                .linkedFramework("CoreAudio"),
                .linkedFramework("SwiftUI")
            ]
        )
    ]
)
