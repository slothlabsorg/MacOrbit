// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "MacOrbit",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "MacOrbit",
            path: "MacOrbit",
            exclude: [
                "Resources/Info.plist",
                "Resources/MacOrbit.entitlements"
            ],
            linkerSettings: [
                .linkedFramework("IOBluetooth"),
                .linkedFramework("Network"),
            ]
        )
    ]
)
