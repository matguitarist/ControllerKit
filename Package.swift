// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ControllerKit",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    products: [
        // Controllers, their families and buttons, the names printed on them (English and French) and their icons.
        .library(name: "ControllerKit", targets: ["ControllerKit"]),
        // The SwiftUI pieces: a button's icon, and its icon with its name.
        .library(name: "ControllerKitUI", targets: ["ControllerKitUI"]),
        // Prints each connected controller and every press, to check a real one.
        .executable(name: "controller-probe", targets: ["controller-probe"]),
    ],
    targets: [
        .target(name: "ControllerKit", resources: [.process("Resources"), .copy("Icons")]),
        .target(name: "ControllerKitUI", dependencies: ["ControllerKit"], resources: [.process("Resources")]),
        .executableTarget(name: "controller-probe", dependencies: ["ControllerKit"]),
        .testTarget(name: "ControllerKitTests", dependencies: ["ControllerKit", "ControllerKitUI"]),
    ]
)
