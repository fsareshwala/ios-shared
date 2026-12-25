// swift-tools-version: 5.9

import PackageDescription

let package = Package(
  name: "ios-shared",
  platforms: [
    .iOS(.v15),
  ],
  products: [
    .library(
      name: "AppRating",
      targets: ["AppRating"]
    ),
    .library(
      name: "OtherApps",
      targets: ["OtherApps"]
    ),
    .library(
      name: "UICompatibility",
      targets: ["UICompatibility"]
    ),
  ],
  targets: [
    .target(
      name: "AppRating"
    ),
    .target(
      name: "OtherApps",
      resources: [
        .process("Resources"),
      ]
    ),
    .target(
      name: "UICompatibility"
    ),
    .testTarget(
      name: "AppRatingTests",
      dependencies: ["AppRating"]
    ),
    .testTarget(
      name: "OtherAppsTests",
      dependencies: ["OtherApps"]
    ),
    .testTarget(
      name: "UICompatibilityTests",
      dependencies: ["UICompatibility"]
    ),
  ]
)
