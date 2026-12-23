// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PromptKit",
    platforms: [.iOS(.v17)],
    products: [.library(name: "PromptKit", targets: ["PromptKit"])],
    targets: [.target(name: "PromptKit")]
)
