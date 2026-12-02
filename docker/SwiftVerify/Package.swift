// swift-tools-version: 5.7
import PackageDescription

let package = Package(
    name: "BlogVerify",
    products: [
        .library(name: "BlogModels", targets: ["BlogModels"])
    ],
    targets: [
        .target(
            name: "BlogModels",
            path: "Sources/BlogModels"
        ),
        .testTarget(
            name: "BlogLogicTests",
            dependencies: ["BlogModels"],
            path: "Tests/BlogLogicTests"
        )
    ]
)
