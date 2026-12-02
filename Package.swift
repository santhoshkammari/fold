// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Fold",
    platforms: [
        .iOS("26.0"),
        .macOS("26.0"),
    ],
    products: [
        .library(name: "Fold", targets: ["Fold"]),
    ],
    targets: [
        .target(name: "Fold"),
    ]
)
