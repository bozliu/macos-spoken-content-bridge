// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "macos-spoken-content-bridge",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "spoken-content-bridge-helper", targets: ["spoken-content-bridge-helper"]),
        .executable(name: "spoken-content-bridge-launcher", targets: ["spoken-content-bridge-launcher"])
    ],
    targets: [
        .target(
            name: "SpokenContentBridgeCore"
        ),
        .executableTarget(
            name: "spoken-content-bridge-helper",
            dependencies: ["SpokenContentBridgeCore"]
        ),
        .executableTarget(
            name: "spoken-content-bridge-launcher",
            dependencies: ["SpokenContentBridgeCore"]
        )
    ]
)
