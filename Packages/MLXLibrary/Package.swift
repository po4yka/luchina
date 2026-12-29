// swift-tools-version: 6.0
import PackageDescription

// A separate package, because MLX does not run in the iOS simulator. A Mac can test it with real model files, see docs/MODELS.md.
let package = Package(
    name: "MLXLibrary",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "MLXLibrary", targets: ["MLXLibrary"])],
    dependencies: [
        .package(url: "https://github.com/ml-explore/mlx-swift", exact: "0.33.1"),
        .package(url: "https://github.com/ml-explore/mlx-swift-lm", exact: "3.33.0"),
        .package(url: "https://github.com/huggingface/swift-transformers", exact: "1.4.0"),
    ],
    targets: [
        .target(name: "MLXLibrary", dependencies: [
            .product(name: "MLX", package: "mlx-swift"),
            .product(name: "MLXLLM", package: "mlx-swift-lm"),
            .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
            .product(name: "Tokenizers", package: "swift-transformers"),
        ]),
        .testTarget(name: "MLXLibraryTests", dependencies: ["MLXLibrary"]),
    ]
)
