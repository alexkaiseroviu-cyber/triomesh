// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TriomeshCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "TriomeshCore", targets: ["TriomeshCore"])],
    targets: [.target(name: "TriomeshCore")]
)
