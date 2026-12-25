import PropertyBased
import Testing

@Test func same() {
    Same(
        make: Trial.init,
        show: \.text,
        causes: Trial.causes,
        operations: [
            ("read a seed", { try $0.read() }),
            ("draw values", { $0.draws() }),
            ("draw within a limit", { try $0.limited() }),
            ("shrink a number", { $0.numbers() }),
            ("shrink a collection", { $0.collections() }),
            ("check a property", { try $0.check() }),
        ]
    ).run()
}

var arguments = __CommandLineArguments_v0()
arguments.quiet = true
_ = await __swiftPMEntryPoint(passing: arguments) as CInt
