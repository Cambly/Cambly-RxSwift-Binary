// swift-tools-version: 5.9
// AUTO-GENERATED parts (urls + checksums) are updated by .github/workflows/build-and-release.yml
// when a new release is cut. Manual edits to checksums will be overwritten.
import PackageDescription

let package = Package(
  name: "RxSwift",
  platforms: [.iOS(.v17)],
  products: [
    .library(name: "RxSwift", targets: ["RxSwift"]),
  ],
  targets: [
    .binaryTarget(
      name: "RxSwift",
      url: "https://github.com/Cambly/Cambly-RxSwift-Binary/releases/download/6.9.1/RxSwift.xcframework.zip",
      checksum: "12d41c0fa3fdd8f47308429716f0daf2c66f73cf3c6e8da08ad1f413dd9431b2"
    ),
  ]
)
