import Arbitrary
import Testing

@Suite
struct `Arbitrary Tests` {

    static let record = Arbitrary(
        Arbitrary<Int>.integer(in: -50...50),
        Arbitrary<String>.text(0...6),
        Arbitrary<Double>.number(in: -1...1).optional()
    ).array(0...5)

    @Test(arguments: 0..<50 as Range<UInt64>)
    func `a seed repeats its values and their reductions`(seed: UInt64) throws {
        let first = try Self.record.draw(seed: seed)
        let second = try Self.record.draw(seed: seed)
        #expect(first.value.elementsEqual(second.value, by: ==))
        for (left, right) in zip(first.smaller, second.smaller) {
            #expect(left.value.elementsEqual(right.value, by: ==))
        }
    }

    @Test
    func `seed zero gives the values that follow from its first word`() throws {
        #expect(try Arbitrary<UInt64>.integer().draw(seed: 0).value == 0x3CE1_EA9B_EC4F_F4AF)
        #expect(try Arbitrary<UInt8>.integer().draw(seed: 0).value == 0x3C)
        #expect(try Arbitrary<Int8>.integer().draw(seed: 0).value == -68)
        #expect(
            try Arbitrary<Double>.number(in: 0...1).draw(seed: 0).value
                == (Double(0x3_CE1E_A9BE_C4FF as UInt64) + 0.5) * 0x1p-52
        )
    }

    @Test
    func `a generator hands over one word as the seed`() throws {
        var generator = Random.Seeded(seed: 0)
        let whole = Arbitrary<Int>.integer()
        #expect(try whole.draw(using: &generator).value == whole.draw(seed: 0x3CE1_EA9B_EC4F_F4AF).value)
    }

    @Test
    func `a filter that nothing passes ends after its attempts`() {
        #expect(throws: Arbitrary<Int>.Error.exhausted(attempts: 7)) {
            try Arbitrary<Int>.integer().filter(attempts: 7) { _ in false }.draw(seed: 1)
        }
    }

    @Test
    func `a choice or an element from nothing is empty`() {
        #expect(throws: Arbitrary<Int>.Error.empty) {
            try Arbitrary<Int>.element(of: []).draw(seed: 1)
        }
        #expect(throws: Arbitrary<Int>.Error.empty) {
            try Arbitrary<Int>.choice([(weight: 0, option: .constant(1))]).draw(seed: 1)
        }
    }

    @Test
    func `a choice follows its weights`() throws {
        let choice = Arbitrary<Int>.choice([
            (weight: 1, option: .constant(1)),
            (weight: 0, option: .constant(2)),
            (weight: 3, option: .constant(3)),
        ])
        var counts: [Int: Int] = [:]
        for seed in 0..<4_000 as Range<UInt64> {
            counts[try choice.draw(seed: seed).value, default: 0] += 1
        }
        #expect(counts[2] == nil)
        #expect((850...1_150).contains(counts[1] ?? 0))
        #expect((2_850...3_150).contains(counts[3] ?? 0))
    }

    @Test
    func `a collection has a length inside its stated range, and reaches each`() throws {
        let whole = Arbitrary<UInt8>.integer()
        var arrays: Set<Int> = []
        var sets: Set<Int> = []
        var dictionaries: Set<Int> = []
        for seed in 0..<200 as Range<UInt64> {
            arrays.insert(try whole.array(2...5).draw(seed: seed).value.count)
            sets.insert(try whole.set(2...5).draw(seed: seed).value.count)
            dictionaries.insert(try Arbitrary(whole, whole).dictionary(2...5).draw(seed: seed).value.count)
        }
        #expect(arrays == [2, 3, 4, 5])
        #expect(sets == [2, 3, 4, 5])
        #expect(dictionaries == [2, 3, 4, 5])
    }

    @Test
    func `a set takes what there is, and fails when that is too little`() throws {
        let boolean = Arbitrary<Bool>.boolean
        #expect(try boolean.set(2...9).draw(seed: 4).value == [false, true])
        #expect(throws: Arbitrary<Bool>.Error.exhausted(attempts: 100)) {
            try boolean.set(3...9).draw(seed: 4)
        }
    }

    @Test
    func `an optional is both absent and present`() throws {
        let optional = Arbitrary<Int>.constant(1).optional()
        let drawn = Set(try (0..<50 as Range<UInt64>).map { try optional.draw(seed: $0).value })
        #expect(drawn == [nil, 1])
    }

    @Test
    func `an optional is absent once in four`() throws {
        let optional = Arbitrary<Int>.constant(1).optional()
        let absent = try (0..<4_000 as Range<UInt64>).count { try optional.draw(seed: $0).value == nil }
        #expect((850...1_150).contains(absent))
    }

    @Test(arguments: [-.infinity...0, 0...(.infinity), -.infinity...(.infinity)] as [ClosedRange<Double>])
    func `a number of a range without an end is refused`(range: ClosedRange<Double>) {
        #expect(throws: Arbitrary<Double>.Error.infinite) {
            try Arbitrary<Double>.number(in: range).draw(seed: 1)
        }
    }

    @Test
    func `the widest range of numbers gives a finite one`() throws {
        let widest = Arbitrary<Double>.number(in: -.greatestFiniteMagnitude...(.greatestFiniteMagnitude))
        #expect(try (0..<100 as Range<UInt64>).allSatisfy { try widest.draw(seed: $0).value.isFinite })
    }

    @Test
    func `a generator that fails hands over its error`() {
        struct Broken: Random.Generator {
            mutating func fill(_: inout MutableRawSpan) throws(Random.Error) { throw .entropyNotReady }
        }
        var generator = Broken()
        #expect(throws: Arbitrary<Int>.Error.random(.entropyNotReady)) {
            try Arbitrary<Int>.integer().draw(using: &generator)
        }
    }

    @Test
    func `a choice takes the greatest weights there are`() throws {
        let choice = Arbitrary<Int>.choice([
            (weight: .max, option: .constant(1)),
            (weight: .max, option: .constant(2)),
            (weight: .max, option: .constant(3)),
        ])
        let drawn = Set(try (0..<100 as Range<UInt64>).map { try choice.draw(seed: $0).value })
        #expect(drawn == [1, 2, 3])
    }
}
