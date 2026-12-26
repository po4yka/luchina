// swift-tools-version: 6.0
import PackageDescription

// The released binary of valhalla-mobile 0.6.6 (MIT). The package of that project needs the complete Git history of Valhalla (1.2 GB).
let package = Package(
    name: "RouteLibrary",
    platforms: [.iOS(.v18)],
    products: [.library(name: "RouteLibrary", targets: ["RouteLibrary"])],
    targets: [
        .target(name: "RouteLibrary", dependencies: ["ValhallaWrapper"], linkerSettings: [.linkedLibrary("z")]),
        .binaryTarget(
            name: "ValhallaWrapper",
            url: "https://github.com/Rallista/valhalla-mobile/releases/download/0.6.6/valhalla-wrapper.xcframework.zip",
            checksum: "b28e73f6d314fa7fea9f27f1ce8683867f3afec920411d35dddeb8419bbc5518"
        ),
    ],
    cxxLanguageStandard: .cxx20
)
