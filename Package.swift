// swift-tools-version: 6.2

// Runs the unit tests with `swift test`, on a Mac and without a simulator.
// The app is built by ClimbPulse.xcodeproj. There are no package dependencies.

import PackageDescription

let package = Package(
    name: "ClimbPulse",
    platforms: [.macOS(.v15)],
    targets: [
        .target(
            name: "ClimbPulse",
            path: "ClimbPulse",
            // These need iOS. Everything else in the folder is tested here.
            exclude: [
                "Assets.xcassets",
<<<<<<< HEAD
                "Capture/ClimbMeter.swift",
                "Capture/FrameSource.swift",
=======
>>>>>>> origin/main
                "Capture/PulseCamera.swift",
                "Capture/RecordingSession.swift",
                "ClimbPulseApp.swift",
                "ContentView.swift",
                "Testing",
                "Views"
            ],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "ClimbPulseTests",
            dependencies: ["ClimbPulse"],
            path: "ClimbPulseTests"
        )
    ],
    swiftLanguageModes: [.v5]
)
