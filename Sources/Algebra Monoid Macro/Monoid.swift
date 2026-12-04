#if Syntax
    @attached(member, names: named(monoid))
    public macro Monoid() = #externalMacro(module: "Algebra_Monoid_Macro_Plugin", type: "Derive")
#endif
