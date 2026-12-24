// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "OrbittrackerKit",
    platforms: [
        .iOS(.v18),
        // Nur damit `swift test` ohne Simulator auf dem Mac läuft.
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "OrbittrackerKit",
            targets: ["OrbitCore", "GlobeRenderer", "Features"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/gavineadie/SatelliteKit.git", from: "2.1.2"),
    ],
    targets: [
        // Datenabruf, Cache, SGP4, Koordinaten
        .target(
            name: "OrbitCore",
            dependencies: ["SatelliteKit"],
            resources: [.process("Resources")]
        ),
        // Erde, Satelliten, Bahnlinien, Kamera (RealityKit)
        .target(
            name: "GlobeRenderer",
            dependencies: ["OrbitCore"],
            resources: [.process("Resources")]
        ),
        // Screens, Filter, Suche, Detailansicht
        .target(
            name: "Features",
            dependencies: ["OrbitCore", "GlobeRenderer"]
        ),
        .testTarget(
            name: "OrbitCoreTests",
            dependencies: ["OrbitCore"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "GlobeRendererTests",
            dependencies: ["GlobeRenderer"]
        ),
    ]
)
