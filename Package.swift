// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "IINA",
    platforms: [
        .macOS(.v10_13)
    ],
    products: [
        .library(
            name: "IINACore",
            targets: ["IINACore"]),
        .executable(
            name: "iina-cli-windows",
            targets: ["iina-cli-windows"]),
    ],
    dependencies: [],
    targets: [
        .systemLibrary(
            name: "mpv",
            pkgConfig: "mpv",
            providers: [
                .brew(["mpv"]),
                .apt(["libmpv-dev"])
            ]
        ),
        .target(
            name: "IINACore",
            dependencies: ["mpv"],
            path: "Sources/IINACore"),
        .target(
            name: "iina-cli-windows",
            dependencies: ["IINACore"],
            path: "Sources/iina-cli-windows"),
    ]
)
