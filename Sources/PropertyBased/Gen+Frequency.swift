extension Gen {
    @_documentation(visibility: internal)
    @available(swift 6.2)
    public static func oneOf<Input>(
        _ generators: Generator<Value, AnySequence<Input>>...
    )
        -> Generator<Value, AnySequence<(index: Int, value: Input)>>
    {
        return frequency(
            generators.map { gen in (weight: 1.0, gen) }
        )
    }

    @_documentation(visibility: internal)
    @available(swift 6.2)
    public static func frequency<Input>(
        _ generators: [(weight: FloatLiteralType, gen: Generator<Value, AnySequence<Input>>)]
    )
        -> Generator<Value, AnySequence<(index: Int, value: Input)>>
    {
        precondition(!generators.isEmpty, "At least one generator must be specified.")

        var total: FloatLiteralType = 0
        let options = generators.map { weight, gen in
            precondition(weight >= 0, "Weight must be non-negative, found a weight of \(weight)")

            total += weight
            return (limit: total, gen: gen)
        }

        precondition(total > 0, "At least one generator with a weight above 0 must be specified.")

        return Generator(
            run: { [total] rng, limit throws(GeneratorError) in
                let pick = FloatLiteralType.random(in: 0..<total, using: &rng)
                let index = options.firstIndex { $0.limit > pick }! as Int

                return try (index: index, value: options[index].gen.runFull(&rng, limit).input)
            },
            shrink: { pair in
                let opt = options[pair.index]
                let shrunk = opt.gen._shrinker(pair.value).lazy.map { (index: pair.index, value: $0) }
                return AnySequence(shrunk)
            },
            finalResult: { pair in
                let opt = options[pair.index]
                return opt.gen._mapFilter(pair.value)
            }
        )
    }

    @available(swift 6.2)
    @_disfavoredOverload
    public static func oneOf<each Seq: Sequence>(
        _ generators: repeat Generator<Value, each Seq>
    )
        -> Generator<Value, AnySequence<(index: Int, value: Any)>>
    {
        var gens: [(weight: FloatLiteralType, gen: Generator<Value, AnySequence<Any>>)] = []

        for gen in repeat each generators {
            gens.append((weight: 1.0, gen.eraseToAny()))
        }

        return frequency(gens)
    }

    @available(swift 6.2)
    @_disfavoredOverload
    public static func frequency<each Seq: Sequence>(
        _ generators: repeat (weight: FloatLiteralType, gen: Generator<Value, each Seq>)
    )
        -> Generator<Value, AnySequence<(index: Int, value: Any)>>
    {
        var gens: [(weight: FloatLiteralType, gen: Generator<Value, AnySequence<Any>>)] = []

        for (weight, gen) in repeat each generators {
            gens.append((weight: weight, gen.eraseToAny()))
        }

        return frequency(gens)
    }
}
