// swift-tools-version: 6.1
import PackageDescription

var products: [Product] = [
    .library(name: "InkpotCore", targets: ["InkpotCore"])
]

var targets: [Target] = [
    .target(name: "InkpotCore"),
    .testTarget(name: "InkpotCoreTests", dependencies: ["InkpotCore"]),
]

#if os(macOS)
products.append(.executable(name: "Inkpot", targets: ["Inkpot"]))
targets.append(
    .executableTarget(
        name: "Inkpot",
        dependencies: ["InkpotCore"],
        exclude: ["Resources/AppIcon.svg", "Resources/SimgeKatmanlari"],
        resources: [.copy("Resources/Fonts")]
    )
)
targets.append(.testTarget(name: "InkpotTests", dependencies: ["Inkpot", "InkpotCore"]))
#endif

let package = Package(
    name: "Inkpot",
    platforms: [.macOS("26.0")],
    products: products,
    targets: targets
)
