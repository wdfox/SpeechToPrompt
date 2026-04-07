// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "SpeechToPrompt",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(
            name: "SpeechToPrompt",
            targets: ["SpeechToPromptApp"]
        ),
    ],
    targets: [
        .executableTarget(
            name: "SpeechToPromptApp"
        ),
        .testTarget(
            name: "SpeechToPromptAppTests",
            dependencies: ["SpeechToPromptApp"]
        ),
    ]
)
