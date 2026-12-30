// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BaconPigMac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "BaconPigMac", targets: ["BaconPigMac"])
    ],
    targets: [
        .executableTarget(
            name: "BaconPigMac",
            path: "Sources/BaconPigMac",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Carbon")
            ]
        )
    ]
)
