// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TodoTest",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "TodoTest",
            path: "Sources/TodoTest"
        ),
        .testTarget(
            name: "TodoTestTests",
            dependencies: ["TodoTest"],
            path: "Tests/TodoTestTests"
        )
    ]
)
