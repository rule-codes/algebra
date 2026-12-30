# algebra

Use this package when an algebraic structure over a type is a value you choose and pass around, not a protocol the type conforms to: Int under addition and Int under multiplication are two Algebra.Monoid<Element> values.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/algebra", branch: "main")`
- `.product(name: "Algebra", package: "algebra")`
- `.product(name: "Algebra Cardinal", package: "algebra")`, which needs `traits: ["Cardinal"]` on the `.package` line
- `.product(name: "Algebra Modular", package: "algebra")`, which needs `traits: ["Modular"]` on the `.package` line
- `.product(name: "Algebra Monoid Macro", package: "algebra")`
- `.product(name: "Algebra Shape", package: "algebra")`, which needs `traits: ["Shape"]` on the `.package` line
- `.product(name: "Algebra Shape Syntax", package: "algebra")`, which needs `traits: ["Syntax"]` on the `.package` line
- `.product(name: "Algebra Test Support", package: "algebra")`

## Products

- `Algebra` (library)
- `Algebra Cardinal` (library)
- `Algebra Modular` (library)
- `Algebra Monoid Macro` (library)
- `Algebra Shape` (library)
- `Algebra Shape Syntax` (library)
- `Algebra Test Support` (library)

## Traits

- `Cardinal`
- `Modular`
- `Shape`
- `Syntax`
- `Symmetry`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Algebra

- `Algebra` (enum)
- `Algebra.Boolean` (struct)
- `Algebra.Field` (struct)
- `Algebra.Field.Error` (enum)
- `Algebra.Field.Unit` (struct)
- `Algebra.Group` (struct)
- `Algebra.Group.Abelian` (struct)
- `Algebra.Lattice` (struct)
- `Algebra.Law` (enum)
- `Algebra.Law.Action` (enum)
- `Algebra.Law.Annihilation` (enum)
- `Algebra.Law.Associativity` (enum)
- `Algebra.Law.Commutativity` (enum)
- `Algebra.Law.Compatibility` (enum)
- `Algebra.Law.Distributivity` (enum)
- `Algebra.Law.Identity` (enum)
- `Algebra.Law.Inverse` (enum)
- `Algebra.Law.Reciprocal` (enum)
- `Algebra.Law.Violation` (struct)
- `Algebra.Magma` (struct)
- `Algebra.Module` (struct)
- `Algebra.Monoid` (struct)
- `Algebra.Monoid.Commutative` (struct)
- `Algebra.Ring` (struct)
- `Algebra.Ring.Commutative` (struct)
- `Algebra.Semigroup` (struct)
- `Algebra.Semilattice` (struct)
- `Algebra.Semiring` (struct)
- `Algebra.Semiring.Commutative` (struct)
- `Algebra.Vector` (enum)
- `Algebra.Vector.Space` (struct)

### Algebra_Modular

- `Algebra.Modular` (enum)
- `Algebra.Modular.Element` (struct)
- `Algebra.Modular.Error` (enum)
- `Algebra.Modular.Modulus` (struct)
- `Algebra.Modular.Modulus.Error` (enum)
- `Algebra.Residual` (protocol)
- `Algebra.Residue` (enum)
- `Algebra.Z` (typealias)

### Algebra_Monoid_Macro

- `Monoid()` (macro)

### Algebra_Shape

- `Algebra.Shape` (enum)
- `Algebra.Shape.Atom` (struct)
- `Algebra.Shape.Construction` (enum)
- `Algebra.Shape.Equation` (struct)
- `Algebra.Shape.Expression` (enum)
- `Algebra.Shape.Failure` (struct)
- `Algebra.Shape.Family` (struct)
- `Algebra.Shape.Interface` (struct)
- `Algebra.Shape.Isomorphism` (struct)
- `Algebra.Shape.Lens` (struct)
- `Algebra.Shape.Mapping` (enum)
- `Algebra.Shape.Mapping.Direction` (enum)
- `Algebra.Shape.Morphism` (struct)
- `Algebra.Shape.Morphism.Term` (enum)
- `Algebra.Shape.Operation` (struct)
- `Algebra.Shape.Polarity` (struct)
- `Algebra.Shape.Polynomial` (enum)
- `Algebra.Shape.Polynomial.Context` (struct)
- `Algebra.Shape.Program` (enum)
- `Algebra.Shape.Program.Batch` (struct)
- `Algebra.Shape.Quotient` (struct)
- `Algebra.Shape.Record` (struct)
- `Algebra.Shape.Record.Field` (struct)
- `Algebra.Shape.Record.Selection` (struct)
- `Algebra.Shape.Recursion` (struct)
- `Algebra.Shape.Recursion.Kind` (enum)
- `Algebra.Shape.Refinement` (struct)
- `Algebra.Shape.Signature` (struct)
- `Algebra.Shape.Theory` (struct)
- `Algebra.Shape.Value` (enum)
- `Algebra.Shape.Variable` (struct)

### Algebra_Shape_Syntax

- `Algebra.Shape.Syntax` (enum)
- `Algebra.Shape.Syntax.Access` (enum)
- `Algebra.Shape.Syntax.Availability` (enum)
- `Algebra.Shape.Syntax.Conformance` (enum)
- `Algebra.Shape.Syntax.Expression` (enum)
- `Algebra.Shape.Syntax.Expression.Coordinate` (struct)
- `Algebra.Shape.Syntax.Initializer` (enum)
- `Algebra.Shape.Syntax.Interpretation` (struct)
- `Algebra.Shape.Syntax.Interpretation.Product` (enum)
- `Algebra.Shape.Syntax.Mapping` (enum)
- `Algebra.Shape.Syntax.Mapping.Parameter` (struct)
- `Algebra.Shape.Syntax.Member` (enum)
- `Algebra.Shape.Syntax.Product` (struct)
- `Algebra.Shape.Syntax.Properties` (struct)
- `Algebra.Shape.Syntax.Properties.Field` (struct)
- `Algebra.Shape.Syntax.Record` (struct)
- `Algebra.Shape.Syntax.Record.Field` (struct)
- `Algebra.Shape.Syntax.Recursion` (enum)
- `Algebra.Shape.Syntax.Traversal` (enum)

### Algebra_Test_Support

- `Algebra.Law.Equation` (enum)

## Laws

- `Algebra.Law.Equation.check(_:over:lhs:rhs:)`
