// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BulkBuddyCore",
    defaultLocalization: "de",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [.library(name: "BulkBuddyCore", targets: ["BulkBuddyCore"])],
    targets: [
        .target(name: "BulkBuddyCore", resources: [.copy("Resources/catalog.json"), .copy("Resources/everyday.json"), .copy("Resources/ideas.json"), .copy("Resources/exercises.json"), .copy("Resources/plans.json")]),
        .testTarget(name: "BulkBuddyCoreTests", dependencies: ["BulkBuddyCore"], resources: [.copy("Resources/golden.json")]),
    ]
)
