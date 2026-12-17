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
            url: "https://github.com/abxy-labs/foil-ios/releases/download/1.5.0/Foil-1.5.0.xcframework.zip",
            checksum: "197dcd1fdbed988a9b78e964efbd6a52f511b5ab1f084ce815f9864c6f1a7049"
        ),
    ]
)
