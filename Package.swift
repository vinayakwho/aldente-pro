// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AlDentePro",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "AlDenteApp",
            targets: ["AlDenteApp"]
        ),
        .executable(
            name: "aldentectl",
            targets: ["aldentectl"]
        ),
        .executable(
            name: "AlDenteTests",
            targets: ["AlDenteTests"]
        )
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "AlDenteApp",
            dependencies: [],
            path: "Sources/AlDenteApp"
        ),
        .executableTarget(
            name: "aldentectl",
            dependencies: [],
            path: "Sources/aldentectl"
        ),
        .executableTarget(
            name: "AlDenteTests",
            dependencies: [],
            path: "Sources/AlDenteTests"
        )
    ]
)
