// swift-tools-version: 6.4

import CompilerPluginSupport
import PackageDescription

let package = Package(
    name: "algebra",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Monoid Macro", targets: ["Monoid Macro"]),
        .library(name: "Type Algebra", targets: ["Type Algebra"]),
        .library(name: "Type Algebra Syntax", targets: ["Type Algebra Syntax"]),
        .library(name: "Algebra", targets: ["Algebra"]),
        .library(name: "Algebra Cardinal", targets: ["Algebra Cardinal"]),

        .library(
            name: "Algebra Foundation Integration",
            targets: ["Algebra Foundation Integration"]
        ),
        .library(name: "Algebra Test Support", targets: ["Algebra Test Support"]),
        .library(
            name: "Algebra Modular",
            targets: ["Algebra Modular"]
        ),
    ],
    traits: [
        .trait(name: "Cardinal", description: "Cardinal.monoid, the commutative monoid of counts under addition"),
        .trait(name: "Symmetry", description: "Absorbed swift-symmetry-algebra: Phase, Rotation and Shear as groups")
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/symmetry", branch: "main"),
        .package(url: "https://github.com/rule-codes/addition", branch: "main"),
        .package(url: "https://github.com/rule-codes/property", branch: "main"),
        .package(url: "https://github.com/rule-codes/subtraction", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/carrier", branch: "main"),
    ],
    targets: [
        .target(
            name: "Algebra Cardinal",
            dependencies: [
                .target(name: "Algebra"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Cardinal"])),
            ],
            path: "Sources/Algebra Cardinal"
        ),
        .testTarget(
            name: "Algebra Cardinal Tests",
            dependencies: [
                .target(name: "Algebra Cardinal")
            ],
            path: "Tests/Algebra Cardinal Tests"
        ),
        .target(name: "Type Algebra", dependencies: []),
        .testTarget(name: "Type Algebra Tests", dependencies: [.target(name: "Type Algebra")]),
        .testTarget(
            name: "Monoid Macro Tests",
            dependencies: [
                .target(name: "Monoid Macro"),
                .target(name: "Algebra Test Support"),
            ]
        ),
        .testTarget(
            name: "Type Algebra Syntax Tests",
            dependencies: [
                .target(name: "Type Algebra Syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "Monoid Macro",
            dependencies: [
                .target(name: "Monoid Macro Plugin"),
                .target(name: "Algebra"),
            ]
        ),
        .macro(
            name: "Monoid Macro Plugin",
            dependencies: [
                .target(name: "Monoid Macro Core"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "Monoid Macro Core",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .target(name: "Type Algebra Syntax"),
            ]
        ),
        .target(
            name: "Type Algebra Syntax",
            dependencies: [
                .target(name: "Type Algebra"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "Algebra",
            dependencies: [
                .product(name: "Symmetry", package: "symmetry")
            ],
            path: "Sources/Algebra"
        ),

        .target(
            name: "Algebra Foundation Integration",
            dependencies: [
                .target(name: "Algebra")
            ],
            path: "Sources/Algebra Foundation Integration"
        ),
        .target(
            name: "Algebra Test Support",
            dependencies: [
                .target(name: "Algebra")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Algebra Tests",
            dependencies: [
                .target(name: "Algebra"),
                .target(name: "Algebra Test Support"),
            ],
            path: "Tests/Algebra Tests"
        ),
        .target(
            name: "Algebra Modular",
            dependencies: [
                .product(name: "Addition", package: "addition"),
                .product(name: "Property", package: "property"),
                .product(name: "Subtraction", package: "subtraction"),

                .target(name: "Algebra"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Carrier", package: "carrier"),
            ],
        ),
        .testTarget(
            name: "Algebra Modular Tests",
            dependencies: [
                .target(name: "Algebra Modular")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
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
