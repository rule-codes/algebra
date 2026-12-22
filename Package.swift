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
        .library(name: "Algebra", targets: ["Algebra"]),
        .library(name: "Algebra Cardinal", targets: ["Algebra Cardinal"]),
        .library(name: "Algebra Modular", targets: ["Algebra Modular"]),
        .library(name: "Algebra Monoid Macro", targets: ["Algebra Monoid Macro"]),
        .library(name: "Algebra Shape", targets: ["Algebra Shape"]),
        .library(name: "Algebra Shape Syntax", targets: ["Algebra Shape Syntax"]),
        .library(name: "Algebra Test Support", targets: ["Algebra Test Support"]),
    ],
    traits: [
        .trait(name: "Cardinal", description: "Cardinal.monoid, the commutative monoid of counts under addition"),
        .trait(
            name: "Modular",
            description: "Algebra Modular: residues modulo n, Algebra.Modular and Algebra.Z<n>"
        ),
        .trait(
            name: "Shape",
            description: "Algebra Shape: type shapes as values, with Ordinal positions and Cardinal counts"
        ),
        .trait(
            name: "Syntax",
            description: "Algebra Shape Syntax and the @Monoid macro, which take swift-syntax",
            enabledTraits: ["Shape"]
        ),
        .trait(name: "Symmetry", description: "Absorbed swift-symmetry-algebra: Phase, Rotation and Shear as groups"),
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
            name: "Algebra",
            dependencies: [
                .product(name: "Symmetry", package: "symmetry")
            ],
            path: "Sources/Algebra"
        ),
        .target(
            name: "Algebra Cardinal",
            dependencies: [
                .target(name: "Algebra"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Cardinal"])),
            ],
            path: "Sources/Algebra Cardinal"
        ),
        .target(
            name: "Algebra Modular",
            dependencies: [
                .target(name: "Algebra"),
                .product(name: "Addition", package: "addition", condition: .when(traits: ["Modular"])),
                .product(name: "Property", package: "property", condition: .when(traits: ["Modular"])),
                .product(name: "Subtraction", package: "subtraction", condition: .when(traits: ["Modular"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Modular"])),
                .product(name: "Ordinal", package: "ordinal", condition: .when(traits: ["Modular"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Modular"])),
                .product(name: "Carrier", package: "carrier", condition: .when(traits: ["Modular"])),
            ]
        ),
        .target(
            name: "Algebra Shape",
            dependencies: [
                .target(name: "Algebra"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
            ]
        ),
        .target(
            name: "Algebra Shape Syntax",
            dependencies: [
                .target(name: "Algebra Shape"),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
            ]
        ),
        .target(
            name: "Algebra Monoid Macro",
            dependencies: [
                .target(name: "Algebra"),
                .target(name: "Algebra Monoid Macro Plugin"),
            ]
        ),
        .macro(
            name: "Algebra Monoid Macro Plugin",
            dependencies: [
                .target(name: "Algebra Shape Syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
            ]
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
        .testTarget(
            name: "Algebra Cardinal Tests",
            dependencies: [
                .target(name: "Algebra Cardinal")
            ],
            path: "Tests/Algebra Cardinal Tests"
        ),
        .testTarget(
            name: "Algebra Modular Tests",
            dependencies: [
                .target(name: "Algebra Modular")
            ]
        ),
        .testTarget(
            name: "Algebra Shape Tests",
            dependencies: [
                .target(name: "Algebra Shape")
            ]
        ),
        .testTarget(
            name: "Algebra Shape Syntax Tests",
            dependencies: [
                .target(name: "Algebra Shape Syntax"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
            ]
        ),
        .testTarget(
            name: "Algebra Monoid Macro Tests",
            dependencies: [
                .target(name: "Algebra Monoid Macro"),
                .target(name: "Algebra Monoid Macro Plugin"),
                .target(name: "Algebra Test Support"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["Syntax"])),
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
