// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LanguageLibrary",
    platforms: [.iOS(.v18)],
    products: [.library(name: "LiteRTLM", targets: ["LiteRTLM"])],
    targets: [
        .target(name: "LiteRTLM", dependencies: ["CLiteRTLM"], swiftSettings: [.swiftLanguageMode(.v5)]),
        .binaryTarget(
            name: "CLiteRTLM",
            url: "https://github.com/google-ai-edge/LiteRT-LM/releases/download/v0.21.0/CLiteRTLM.xcframework.zip",
            checksum: "1bc82b9f478bd4dff4435adf8c23ebf499aa1891c44240a79476b916c7fa5ec5"
        ),
    ]
)
