// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DualSenseRemote",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "DualSenseRemote", targets: ["DualSenseRemote"])
    ],
    targets: [
        .target(
            name: "DualSenseRemote",
            path: "Sources/DualSenseRemote",
            resources: [
                .process("Resources")
            ]
        )
    ]
)