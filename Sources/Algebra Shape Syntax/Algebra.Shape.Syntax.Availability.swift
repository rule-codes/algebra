#if Syntax
    public import SwiftSyntax

    extension Algebra.Shape.Syntax {
        public enum Availability {}
    }

    extension Algebra.Shape.Syntax.Availability {
        public static func attributes(of attributes: AttributeListSyntax) -> AttributeListSyntax? {
            var elements: [AttributeListSyntax.Element] = []
            for attribute in attributes {
                if let kept = element(of: attribute) {
                    elements.append(kept)
                }
            }
            return elements.isEmpty ? nil : AttributeListSyntax(elements)
        }

        private static func element(of element: AttributeListSyntax.Element) -> AttributeListSyntax.Element? {
            if case .ifConfigDecl(let conditional) = element {
                guard let kept = self.conditional(of: conditional) else { return nil }
                return .ifConfigDecl(kept)
                    .with(\.leadingTrivia, element.leadingTrivia)
                    .with(\.trailingTrivia, .newline)
            }
            guard case .attribute(let attribute) = element,
                attribute.attributeName.as(IdentifierTypeSyntax.self)?.name.tokenKind == .identifier("available")
            else { return nil }
            return element
        }

        private static func conditional(of conditional: IfConfigDeclSyntax) -> IfConfigDeclSyntax? {
            var clauses = [IfConfigClauseSyntax]()
            for clause in conditional.clauses {
                guard case .attributes(let nested) = clause.elements, let kept = attributes(of: nested) else {
                    continue
                }
                let clause = clause.with(\.elements, .attributes(kept))
                clauses.append(clauses.isEmpty ? opening(clause) : clause)
            }
            guard !clauses.isEmpty else { return nil }
            return conditional.with(\.clauses, IfConfigClauseListSyntax(clauses))
        }

        private static func opening(_ clause: IfConfigClauseSyntax) -> IfConfigClauseSyntax {
            let clause = clause.detached
            return clause.with(\.poundKeyword, .poundIfToken(trailingTrivia: clause.poundKeyword.trailingTrivia))
        }
    }
#endif
