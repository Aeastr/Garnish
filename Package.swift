// swift-tools-version:6.0

import PackageDescription

let package = Package(
    name: "Ink",
    platforms: [
        .iOS(.v17), .macOS(.v14), .tvOS(.v17), .watchOS(.v10), .visionOS(.v1)
    ],
    products: [
        .library(name: "Ink", targets: ["Ink"])
    ],
    targets: [
        .target(name: "Ink"),
        .testTarget(name: "InkTests", dependencies: ["Ink"])
    ]
)
