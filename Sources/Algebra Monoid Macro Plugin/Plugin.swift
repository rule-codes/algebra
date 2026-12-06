#if Syntax
    import SwiftCompilerPlugin
    import SwiftSyntaxMacros

    @main struct Plugin: CompilerPlugin {
        let providingMacros: [any Macro.Type] = [Derive.self]
    }
#else
    @main enum Plugin {}

    extension Plugin {
        static func main() {}
    }
#endif
