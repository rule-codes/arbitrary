#if (os(macOS) || os(Linux)) && !DEBUG
    import Arbitrary
    import Benchmark
    import Testing

    extension Allocations {
        @Test
        func `several draws are joined, and each smaller one is walked`() {
            let whole = Arbitrary<Int>.Draw(whole: 4, toward: 0)
            let broken = Arbitrary<Double>.Draw(number: 2, in: 0...10)
            var walked = 0
            // CEILING: every smaller draw is a closure over its parts, and each part's walk is an erased iterator.
            Self.record("Arbitrary.Draw.init(_: repeat Arbitrary<each Part>.Draw)", expected: 71) {
                for draw in Arbitrary<(Int, Double)>.Draw(whole, broken).smaller {
                    Benchmark.consume(draw.value)
                    walked += 1
                }
            }
            #expect(walked == 5)
        }
    }
#endif
