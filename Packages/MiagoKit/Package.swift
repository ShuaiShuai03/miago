// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MiagoKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "MiagoKit", targets: ["MiagoKit"])
    ],
    targets: [
        .target(name: "MiagoKit"),
        .testTarget(name: "MiagoKitTests", dependencies: ["MiagoKit"])
    ]
)
