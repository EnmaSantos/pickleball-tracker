// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PickleballKit",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10),
        .macOS(.v14), // so `swift test` runs on a Mac without a simulator
    ],
    products: [
        .library(name: "PickleballKit", targets: ["PickleballKit"])
    ],
    targets: [
        .target(name: "PickleballKit"),
        .testTarget(name: "PickleballKitTests", dependencies: ["PickleballKit"]),
    ]
)
