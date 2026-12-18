// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Foil",
    platforms: [
        .iOS(.v14),
        .macCatalyst(.v14),
    ],
    products: [
        .library(
            name: "Foil",
            targets: ["Foil"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "Foil",
            url: "https://github.com/abxy-labs/foil-ios/releases/download/1.6.0/Foil-1.6.0.xcframework.zip",
            checksum: "16960d677d64944e7f519eda4064aaf8575a9a476e262bd793ddf1ce90937562"
        ),
    ]
)
