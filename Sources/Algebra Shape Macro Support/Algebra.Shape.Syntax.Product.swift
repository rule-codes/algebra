#if Syntax
    public import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public struct Product {
            public let declaration: StructDeclSyntax
            public let properties: Algebra.Shape.Syntax.Properties
            public let parameters: [String]
            public let fields: [Algebra.Shape.Syntax.Expression]
            public let access: String

            public init(
                _ declaration: StructDeclSyntax,
                arity: Cardinal,
                memberwise initializer: Algebra.Shape.Syntax.Initializer = .required
            ) throws(Algebra.Shape.Failure) {
                self.declaration = declaration
                properties = Algebra.Shape.Syntax.Properties(declaration, memberwise: initializer)
                if !properties.diagnostics.isEmpty {
                    throw Algebra.Shape.Failure(properties.diagnostics.joined(separator: "; "))
                }
                guard let clause = declaration.genericParameterClause, Int(exactly: arity) == clause.parameters.count,
                    clause.parameters.allSatisfy({ $0.inheritedType == nil }),
                    declaration.genericWhereClause == nil
                else {
                    throw Algebra.Shape.Failure("requires \(Int(clamping: arity)) unconstrained type parameter(s)")
                }
                let names = clause.parameters.map(\.name.text)
                parameters = names
                fields = properties.fields.map {
                    Algebra.Shape.Syntax.Expression($0.type, parameters: Set(names))
                }
                if let reason = fields.compactMap(\.diagnostic).first { throw Algebra.Shape.Failure(reason) }
                access = Algebra.Shape.Syntax.Recursion.access(of: declaration)
            }
            @available(*, deprecated, message: "rewrite: .init($0, arity: try Cardinal($1), memberwise: $2 ? .required : .waived)")
            @_disfavoredOverload
            public init(_ declaration: StructDeclSyntax, arity: Int, reconstructing: Bool) throws(Algebra.Shape.Failure) {
                guard let count = UInt(exactly: arity) else {
                    throw Algebra.Shape.Failure("requires \(arity) unconstrained type parameter(s)")
                }
                try self.init(declaration, arity: Cardinal(count), memberwise: reconstructing ? .required : .waived)
            }
            @available(*, deprecated, message: "rewrite: .init($0, arity: try Cardinal($1))")
            @_disfavoredOverload
            public init(_ declaration: StructDeclSyntax, arity: Int) throws(Algebra.Shape.Failure) {
                guard let count = UInt(exactly: arity) else {
                    throw Algebra.Shape.Failure("requires \(arity) unconstrained type parameter(s)")
                }
                try self.init(declaration, arity: Cardinal(count))
            }
        }

    }
#endif
