#if Syntax
    import SwiftSyntax
    public import Algebra_Shape

    extension Algebra.Shape.Syntax {
        public enum Mapping {
            public static func apply(
                _ type: Expression,
                to value: String,
                forward: [String: String],
                backward: [String: String] = [:]
            ) throws(Algebra.Shape.Failure) -> String {
                let plan = try Algebra.Shape.Mapping.derive(
                    type.algebra,
                    forward: Set(forward.keys.map(Algebra.Shape.Variable.init)),
                    backward: Set(backward.keys.map(Algebra.Shape.Variable.init))
                )
                return try emit(
                    plan,
                    shape: type,
                    value: value,
                    forward: forward,
                    backward: backward,
                    depth: 0
                )
            }
            @available(*, deprecated, message: "rewrite: apply($0, to: $1, forward: $2, backward: $3)")
            public static func apply(
                _ type: Expression,
                to value: String,
                forward: [String: String],
                backward: [String: String],
                depth: Int
            ) throws(Algebra.Shape.Failure) -> String {
                try apply(type, to: value, forward: forward, backward: backward)
            }

            private static func emit(
                _ plan: Algebra.Shape.Mapping,
                shape: Expression,
                value: String,
                forward: [String: String],
                backward: [String: String],
                depth: Int
            ) throws(Algebra.Shape.Failure) -> String {
                switch (plan, shape) {
                case (.identity, _): return value

                case (.transform(let variable, let direction), _):
                    guard let transform = (direction == .forward ? forward : backward)[variable.name]
                    else {
                        throw Algebra.Shape.Failure("missing Swift representation of a mapping")
                    }
                    return "\(transform)(\(value))"

                case (.list(let child), .array(let element)):
                    let variable = "element\(depth)"
                    return
                        "(\(value)).map { \(variable) in \(try emit(child, shape: element, value: variable, forward: forward, backward: backward, depth: depth + 1)) }"

                case (.sum(let children), .optional(let element)):
                    guard children.count == 2 else {
                        throw Algebra.Shape.Failure("optional mapping must have two alternatives")
                    }
                    let variable = "element\(depth)"
                    return
                        "(\(value)).map { \(variable) in \(try emit(children[1], shape: element, value: variable, forward: forward, backward: backward, depth: depth + 1)) }"

                case (.product(let children), .tuple(let coordinates)):
                    guard children.count == coordinates.count else {
                        throw Algebra.Shape.Failure("tuple mapping arity mismatch")
                    }
                    let fields = try coordinates.enumerated().map { (index, coordinate) throws(Algebra.Shape.Failure) in
                        let label = coordinate.label.map { $0 == "_" ? "" : "\($0): " } ?? ""
                        return label
                            + (try emit(
                                children[index],
                                shape: coordinate.type,
                                value: "(\(value)).\(index)",
                                forward: forward,
                                backward: backward,
                                depth: depth + 1
                            ))
                    }
                    return "(\(fields.joined(separator: ", ")))"

                case (.exponential(let domain, let codomain), .arrow(let inputs, let output)):
                    guard case .product(let children) = domain, children.count == inputs.count else {
                        throw Algebra.Shape.Failure("function mapping arity mismatch")
                    }
                    let arguments = inputs.indices.map { "argument\(depth)_\($0)" }
                    let mapped = try inputs.enumerated().map { (index, input) throws(Algebra.Shape.Failure) in
                        try emit(
                            children[index],
                            shape: input,
                            value: arguments[index],
                            forward: forward,
                            backward: backward,
                            depth: depth + 1
                        )
                    }
                    let call = "(\(value))(\(mapped.joined(separator: ", ")))"
                    let result = try emit(
                        codomain,
                        shape: output,
                        value: call,
                        forward: forward,
                        backward: backward,
                        depth: depth + 1
                    )
                    return
                        "{ \(arguments.isEmpty ? "" : arguments.joined(separator: ", ") + " in ")\(result) }"

                default: throw Algebra.Shape.Failure("Swift representation does not match the derived mapping")
                }
            }
        }
    }
#endif
