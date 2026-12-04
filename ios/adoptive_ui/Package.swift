// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "adoptive_ui",
    platforms: [
        .iOS("12.0")
    ],
    products: [
        .library(name: "adoptive-ui", targets: ["adoptive_ui"])
    ],
    dependencies: [],
    targets: [
        .target(
            name: "adoptive_ui",
            dependencies: [],
            resources: []
        )
    ]
)
