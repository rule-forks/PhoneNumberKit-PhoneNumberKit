// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "PhoneNumberKit-PhoneNumberKit",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "PhoneNumberKit", targets: ["PhoneNumberKit"]),
        .library(name: "PhoneNumberKit-Static", type: .static, targets: ["PhoneNumberKit"]),
        .library(name: "PhoneNumberKit-Dynamic", type: .dynamic, targets: ["PhoneNumberKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/google-libphonenumber", branch: "main"),
        .package(url: "https://github.com/rule-codes/lock", branch: "main"),
    ],
    targets: [
        .target(
            name: "PhoneNumberKit",
            dependencies: [
                .product(name: "Google Libphonenumber", package: "google-libphonenumber"),
                .product(name: "Lock", package: "lock"),
            ],
            resources: [
                .process("Resources/PhoneNumberMetadata.json"),
                .copy("Resources/PrivacyInfo.xcprivacy"),
            ]
        ),
        .testTarget(
            name: "PhoneNumberKitTests",
            dependencies: [
                .target(name: "PhoneNumberKit")
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "PhoneNumberKit Adapter Tests",
            dependencies: [
                .target(name: "PhoneNumberKit")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro, .test].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
