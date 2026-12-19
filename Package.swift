// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "AstroneerForMacOS",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "astroneer-macos", targets: ["AstroneerCLI"])
    ],
    targets: [
        .target(name: "AstroneerBuilder"),
        .executableTarget(
            name: "AstroneerCLI",
            dependencies: ["AstroneerBuilder"]
        ),
        .testTarget(
            name: "AstroneerBuilderTests",
            dependencies: ["AstroneerBuilder"]
        )
    ]
)
