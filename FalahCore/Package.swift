// swift-tools-version:6.0

import PackageDescription

let package = Package(
    name: "FalahCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "FalahCore", targets: ["FalahCore"])
    ],
    dependencies: [
        .package(url: "https://github.com/batoulapps/adhan-swift", exact: "1.5.0")
    ],
    targets: [
        .target(
            name: "FalahCore",
            dependencies: [.product(name: "Adhan", package: "adhan-swift")]
        ),
        .testTarget(
            name: "FalahCoreTests",
            dependencies: ["FalahCore"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
