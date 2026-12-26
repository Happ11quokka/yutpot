// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "YutPotKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "ThrowDetection", targets: ["ThrowDetection"]),
        .library(name: "ThrowScene", targets: ["ThrowScene"]),
        .library(name: "YutnoriRules", targets: ["YutnoriRules"]),
        .library(name: "MatchRecords", targets: ["MatchRecords"]),
        .library(name: "Signals", targets: ["Signals"]),
    ],
    targets: [
        // Seam 1: motion samples or a button press in, one `Throw` out. No UI, no physics.
        .target(name: "ThrowDetection"),
        // Seam 2: one `Throw` in, the faces the simulation came to rest on out.
        .target(name: "ThrowScene", dependencies: ["ThrowDetection"]),
        // Seam 3: pure yutnori rules. Knows no screen, sensor or random number.
        .target(name: "YutnoriRules"),
        // The match under way, finished matches and the last settings, in files.
        .target(name: "MatchRecords", dependencies: ["YutnoriRules"]),
        // What may be told about the use of the app, and when to remind of it. Knows no Firebase.
        .target(name: "Signals", dependencies: ["YutnoriRules"]),

        // Mac-only tooling: runs many throws headless, for the tests and for measuring.
        .target(name: "ThrowLab", dependencies: ["ThrowScene", "ThrowDetection", "YutnoriRules"]),
        .executableTarget(name: "throw-measure", dependencies: ["ThrowLab"]),

        .testTarget(name: "ThrowDetectionTests", dependencies: ["ThrowDetection"]),
        .testTarget(name: "ThrowSceneTests", dependencies: ["ThrowLab"]),
        .testTarget(name: "YutnoriRulesTests", dependencies: ["YutnoriRules", "MatchRecords"]),
        .testTarget(name: "SignalsTests", dependencies: ["Signals"]),
    ]
)
