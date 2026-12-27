import Arbitrary
import Testing

@Suite
struct `Arbitrary.scalar Tests` {

    @Test
    func `a range over the surrogates reaches both sides of them`() throws {
        let scalars = Arbitrary<Unicode.Scalar>.scalar(in: "\u{D7FE}"..."\u{E001}")
        let drawn = Set(try (0..<100 as Range<UInt64>).map { try scalars.draw(seed: $0).value })
        #expect(drawn == ["\u{D7FE}", "\u{D7FF}", "\u{E000}", "\u{E001}"])
    }

    @Test
    func `a range on one side of the surrogates stays inside itself`() throws {
        let upper = Arbitrary<Unicode.Scalar>.scalar(in: "\u{E000}"..."\u{E001}")
        let drawn = Set(try (0..<100 as Range<UInt64>).map { try upper.draw(seed: $0).value })
        #expect(drawn == ["\u{E000}", "\u{E001}"])
    }

    @Test
    func `a character of a range is reduced toward its start`() throws {
        let greek = Arbitrary<Character>.character(in: "α"..."ω")
        for seed in 0..<50 as Range<UInt64> {
            let draw = try greek.draw(seed: seed)
            #expect(("α"..."ω").contains(draw.value))
            #expect(draw.smallest { _ in true }.value == "α")
        }
    }

    @Test
    func `the last scalars there are can be drawn`() throws {
        let last = Arbitrary<Unicode.Scalar>.scalar(in: "\u{10FFFE}"..."\u{10FFFF}")
        let drawn = Set(try (0..<100 as Range<UInt64>).map { try last.draw(seed: $0).value })
        #expect(drawn == ["\u{10FFFE}", "\u{10FFFF}"])
    }
}
