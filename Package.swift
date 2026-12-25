// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "ios-dev-agent",
  platforms: [
    .macOS(.v14),
  ],
  products: [
    .library(name: "AgentCore", targets: ["AgentCore"]),
    .executable(name: "ios-agent", targets: ["ios-agent"]),
  ],
  targets: [
    .target(
      name: "AgentCore"
    ),
    .executableTarget(
      name: "ios-agent",
      dependencies: ["AgentCore"]
    ),
    .testTarget(
      name: "AgentCoreTests",
      dependencies: ["AgentCore"]
    ),
  ]
)
