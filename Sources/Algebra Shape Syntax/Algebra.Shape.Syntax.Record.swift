#if Syntax
    import Standard_Library_Extensions
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public struct Record {
            public let fields: [Field]
            public let algebra: Algebra.Shape.Record
            public init(_ fields: [Field]) throws(Algebra.Shape.Failure) {
                self.fields = fields
                algebra = try Algebra.Shape.Record(
                    fields.map { .init($0.name, .atom(.init($0.type, scope: ["Swift"]))) }
                )
            }
            public init(
                _ algebra: Algebra.Shape.Record,
                representation: (Algebra.Shape.Record.Field) throws(Algebra.Shape.Failure) -> Field
            ) rethrows {
                self.algebra = algebra
                self.fields = try algebra.fields.map(representation)
            }
            private init(algebra: Algebra.Shape.Record, fields: [Field]) {
                self.algebra = algebra
                self.fields = fields
            }
        }
    }

    extension Algebra.Shape.Syntax.Record {
        public func selecting(_ labels: [String]) throws(Algebra.Shape.Failure) -> Self {
            let selection = try algebra.selecting(labels)
            return Self(algebra: selection.record, fields: selection.indices.compactMap { fields.element(at: $0) })
        }
        public var spelling: String {
            fields.isEmpty
                ? "Void"
                : fields.count == 1
                    ? fields[0].type : "(" + fields.map(\.type).joined(separator: ", ") + ")"
        }
        public func unpacking(_ value: String) -> Algebra.Shape.Syntax.Interpretation.Product {
            .product(fields.indices.map { .value(fields.count == 1 ? value : "\(value).\($0)") })
        }
        public func declarations(access: String) -> [String] {
            fields.map {
                "\($0.access ?? access)\($0.mutable ? "var" : "let") \($0.name): \($0.type)"
                    + ($0.initial.map { " = \($0)" } ?? "")
            }
        }
        private func internalName(of field: Field) -> String {
            guard field.binding == "self" || field.binding == "`self`" else { return field.binding }
            var name = "self_"
            while fields.contains(where: { $0.binding == name }) { name += "_" }
            return name
        }
        private var assignable: [Field] {
            fields.contains(where: \.isSettled) ? fields.filter { !$0.isSettled } : fields
        }
        public var parameters: String {
            assignable.map { field in
                let binding = internalName(of: field)
                let name = field.label == binding ? binding : "\(field.label) \(binding)"
                return "\(name): \(field.argument)" + (field.initial.map { " = \($0)" } ?? "")
            }.joined(separator: ", ")
        }
        public func initializer(
            access: String,
            parameters selected: [String]? = nil,
            prelude: String = ""
        ) throws(Algebra.Shape.Failure) -> String {
            let record = try selected.map(selecting) ?? self
            let assignments = record.assignable.reduce(into: "") { lines, field in
                if !lines.isEmpty { lines += "\n" }
                lines += "self.\(field.name) = \(record.internalName(of: field))"
            }
            return
                "\(access)init(\(record.parameters)) {\n\(prelude.isEmpty ? "" : prelude + "\n")\(assignments)\n}"
        }
    }
    extension Algebra.Shape.Syntax.Record {
        public func projecting(_ value: String) -> Algebra.Shape.Syntax.Interpretation.Product {
            .product(fields.map { .value("\(value).\($0.name)") })
        }

        public func constructing(
            _ name: String,
            from value: Algebra.Shape.Syntax.Interpretation.Product
        ) throws(Algebra.Shape.Failure) -> String {
            guard case .product(let components) = value, components.count == fields.count else {
                throw Algebra.Shape.Failure("record construction requires one value per field")
            }
            return name + "("
                + zip(fields, components).compactMap { field, component -> String? in
                    guard !field.isSettled else { return nil }
                    return (field.label == "_" ? "" : "\(Algebra.Shape.Syntax.Recursion.argument(field.label)): ") + component.expression
                }.joined(separator: ", ") + ")"
        }
    }

    extension Algebra.Shape.Syntax.Record: Swift.Sendable {}
    extension Algebra.Shape.Syntax.Record: Swift.Equatable {}
    extension Algebra.Shape.Syntax.Record: Swift.Hashable {}
#endif
