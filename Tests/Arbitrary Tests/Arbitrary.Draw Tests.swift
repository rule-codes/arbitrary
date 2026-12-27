import Arbitrary
import Testing

@Suite
struct `Arbitrary.Draw Tests` {

    static func reduced<Value>(
        _ arbitrary: Arbitrary<Value>,
        where fails: (Value) -> Bool
    ) throws -> [Value] {
        var smallest: [Value] = []
        for seed in 0..<300 as Range<UInt64> {
            let draw = try arbitrary.draw(seed: seed)
            guard fails(draw.value) else { continue }
            let search = draw.smallest(where: fails)
            #expect(search.isFinished)
            smallest.append(search.value)
        }
        try #require(smallest.count >= 20)
        return smallest
    }

    @Test
    func `an integer ends at the first that fails, on either side of zero`() throws {
        #expect(try Self.reduced(.integer()) { (value: Int) in value > 17 }.allSatisfy { $0 == 18 })
        #expect(try Self.reduced(.integer()) { (value: Int) in value < -17 }.allSatisfy { $0 == -18 })
        #expect(try Self.reduced(.integer()) { (_: Int8) in true }.allSatisfy { $0 == 0 })
        #expect(try Self.reduced(.integer(in: 5...90)) { (_: UInt8) in true }.allSatisfy { $0 == 5 })
        let wide = UInt128(1) << 70
        #expect(try Self.reduced(.integer()) { (value: UInt128) in value > wide }.allSatisfy { $0 == wide + 1 })
    }

    @Test
    func `a number ends at the simplest that fails`() throws {
        let doubles = Arbitrary<Double>.number(in: -100...100)
        #expect(try Self.reduced(doubles) { $0 > 0.3 }.allSatisfy { $0 == 1 })
        #expect(try Self.reduced(doubles) { $0 < -7.5 }.allSatisfy { $0 == -8 })
        let share = Arbitrary<Float>.number(in: 0...0.9)
        #expect(try Self.reduced(share) { $0 > 0.3 }.allSatisfy { $0 == 0.5 })
        #expect(try Self.reduced(share) { $0 > 0.5 }.allSatisfy { $0 == 0.75 })
    }

    @Test
    func `a number of a range without zero ends at the nearest end`() throws {
        let range = Arbitrary<Double>.number(in: 2.25...9)
        #expect(try Self.reduced(range) { _ in true }.allSatisfy { $0 == 2.25 })
        #expect(try Self.reduced(range) { $0 > 2.25 }.allSatisfy { $0 == 3 })
    }

    @Test
    func `the smallest number above zero is still reduced`() {
        let search = Arbitrary<Double>.Draw(number: .leastNonzeroMagnitude, in: 0...1).smallest { $0 > 0 }
        #expect(search.value == 1)
        #expect(search.isFinished)
        let large = Arbitrary<Double>.Draw(number: .greatestFiniteMagnitude, in: 0...(.greatestFiniteMagnitude))
        #expect(large.smallest { $0 > 1_000 }.value == 1_001)
    }

    @Test
    func `a mapped value goes through its source`() throws {
        let tripled = Arbitrary<Int>.integer(in: 0...10_000).map { $0 * 3 }
        #expect(try Self.reduced(tripled) { $0 > 10 }.allSatisfy { $0 == 12 })
    }

    @Test
    func `a filtered value stays inside its filter`() throws {
        let even = Arbitrary<Int>.integer(in: 0...10_000).filter { $0.isMultiple(of: 2) }
        #expect(try Self.reduced(even) { $0 > 30 }.allSatisfy { $0 == 32 })
    }

    @Test
    func `several values are each reduced`() throws {
        let several = Arbitrary(
            Arbitrary<Int>.integer(in: 0...1_000),
            Arbitrary<Bool>.boolean,
            Arbitrary<Character>.ascii
        )
        let smallest = try Self.reduced(several) { $0.0 >= 5 && $0.1 && $0.2 != "a" }
        #expect(smallest.allSatisfy { $0 == (5, true, "b") })
    }

    @Test
    func `an array loses what does not matter`() throws {
        let numbers = Arbitrary<Int>.integer(in: 0...1_000).array(0...20)
        #expect(try Self.reduced(numbers) { $0.contains { $0 >= 10 } }.allSatisfy { $0 == [10] })
        #expect(try Self.reduced(numbers) { $0.count >= 3 }.allSatisfy { $0 == [0, 0, 0] })
        #expect(try Self.reduced(numbers) { $0 != $0.sorted() }.allSatisfy { $0 == [1, 0] })
    }

    @Test
    func `a collection keeps its least length`() throws {
        let whole = Arbitrary<Int>.integer(in: 0...1_000)
        #expect(try Self.reduced(whole.array(2...9)) { _ in true }.allSatisfy { $0 == [0, 0] })
        #expect(try Self.reduced(whole.set(3...9)) { _ in true }.allSatisfy { $0 == [0, 1, 2] })
    }

    @Test
    func `a dictionary is reduced to one simple pair`() throws {
        let pairs = Arbitrary(Arbitrary<Int>.integer(in: 0...99), Arbitrary<Int>.integer(in: 0...99))
        let smallest = try Self.reduced(pairs.dictionary(0...8)) { $0.values.contains { $0 > 40 } }
        #expect(smallest.allSatisfy { $0 == [0: 41] })
    }

    @Test
    func `a dictionary whose keys would meet is not a smaller one`() throws {
        let pairs = Arbitrary(Arbitrary<Int>.integer(in: 0...99), Arbitrary<Int>.integer(in: 0...99))
        let smallest = try Self.reduced(pairs.dictionary(0...8)) { $0.count >= 2 }
        #expect(smallest.allSatisfy { $0 == [0: 0, 1: 0] })
    }

    @Test
    func `an optional is absent where that fails, else as small as its value`() throws {
        let optional = Arbitrary<Int>.integer(in: 0...1_000).optional()
        #expect(try Self.reduced(optional) { _ in true }.allSatisfy { $0 == nil })
        #expect(try Self.reduced(optional) { ($0 ?? 0) >= 7 }.allSatisfy { $0 == 7 })
    }

    @Test
    func `a choice falls back to an earlier option where that fails too`() throws {
        let choice = Arbitrary<Int>.choice(.integer(in: 0...9), .integer(in: 100...999))
        #expect(try Self.reduced(choice) { _ in true }.allSatisfy { $0 == 0 })
        #expect(try Self.reduced(choice) { $0 > 200 }.allSatisfy { $0 == 201 })
    }

    @Test
    func `text is reduced to its shortest and simplest`() throws {
        let text = Arbitrary<String>.text(0...30)
        #expect(try Self.reduced(text) { $0.contains(where: \.isNumber) }.allSatisfy { $0 == "0" })
        #expect(try Self.reduced(text) { $0.count > 2 }.allSatisfy { $0 == "aaa" })
    }

    @Test
    func `a stated reduction is followed`() {
        let draw = Arbitrary<String>.Draw("abcdef") { value in
            value.isEmpty ? [] : [String(value.dropLast())]
        }
        #expect(draw.smallest { $0.contains("c") }.value == "abc")
    }

    @Test
    func `an error of the test ends the search`() {
        #expect(throws: CancellationError.self) {
            try Arbitrary<Int>.Draw(whole: 9, toward: 0).smallest { _ in throw CancellationError() }
        }
    }

    @Test
    func `an integer steps back by halves of its distance`() {
        func smaller<Value: FixedWidthInteger>(_ value: Value, toward target: Value) -> [Value] {
            Arbitrary<Value>.Draw(whole: value, toward: target).smaller.map(\.value)
        }
        #expect(smaller(100, toward: 0) == [0, 50, 75, 88, 94, 97, 99])
        #expect(smaller(Int8.max, toward: .min) == [-128, 0, 64, 96, 112, 120, 124, 126])
        #expect(smaller(Int8.min, toward: .max) == [127, -1, -65, -97, -113, -121, -125, -127])
        #expect(smaller(1, toward: 0) == [0])
        #expect(smaller(0, toward: 0) == [])
    }

    @Test
    func `a number steps back over whole ones, and a broken one over coarser ones`() {
        func smaller(_ value: Double, in range: ClosedRange<Double>) -> [Double] {
            Arbitrary<Double>.Draw(number: value, in: range).smaller.map(\.value)
        }
        #expect(smaller(10, in: 0...10) == [0, 5, 7, 8, 9])
        #expect(smaller(-10, in: -10...0) == [0, -5, -7, -8, -9])
        #expect(smaller(2.625, in: 0...10) == [0, 2, 3, 2.5, 3, 2.5, 2.75])
    }

    @Test
    func `a number has nothing smaller in a range without a finite target`() {
        let draw = Arbitrary<Double>.Draw(number: 3, in: .infinity ... .infinity)
        #expect(draw.smaller.map(\.value) == [])
    }

    @Test
    func `a choice passes over an earlier option that gives no value`() throws {
        let nothing = Arbitrary<Int>.integer().filter(attempts: 1) { _ in false }
        let choice = Arbitrary<Int>.choice([
            (weight: 1, option: nothing),
            (weight: .max, option: .integer(in: 5...90)),
        ])
        #expect(try choice.draw(seed: 1).smallest { $0 > 7 }.value == 8)
    }
}
