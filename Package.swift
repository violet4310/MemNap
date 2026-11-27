// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MemNap",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(name: "MemNapCore", targets: ["MemNapCore"]),
        .executable(name: "MemNap", targets: ["MemNap"]),
    ],
    targets: [
        .target(
            name: "MemNapCore",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("IOKit"),
                .linkedFramework("CoreAudio"),
            ]
        ),
        .executableTarget(
            name: "MemNap",
            dependencies: ["MemNapCore"],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("UserNotifications"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .executableTarget(
            name: "MemNapTests",
            dependencies: ["MemNapCore"],
            path: "Tests/MemNapCoreTests"
        ),
    ]
)
