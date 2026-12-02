// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Fold",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "Fold", targets: ["Fold"]),
    ],
    targets: [
        .target(name: "Fold"),
    ]
)
