// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "PetStudio",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "PetStudio", targets: ["PetStudio"]),
        .executable(name: "petstudio", targets: ["PetStudioTool"])
    ],
    targets: [
        .target(
            name: "PetStudio",
            resources: [.copy("Resources/PetShaders.txt")],
            swiftSettings: [.unsafeFlags(["-Ounchecked"], .when(configuration: .debug))]
        ),
        .executableTarget(name: "PetStudioTool", dependencies: ["PetStudio"]),
        .testTarget(name: "PetStudioTests", dependencies: ["PetStudio"])
    ]
)
