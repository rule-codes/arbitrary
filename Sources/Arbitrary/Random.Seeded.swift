import Cardinal
import Random

extension Random.Seeded {

    mutating func whole<Integer: FixedWidthInteger>(
        in range: ClosedRange<Integer>
    ) throws(_ArbitraryError) -> Integer {
        do throws(Random.Error) { return try integer(in: range) } catch { throw .random(error) }
    }

    mutating func count(in range: ClosedRange<Cardinal>) throws(_ArbitraryError) -> Int {
        Int(clamping: try whole(in: UInt(range.lowerBound)...UInt(range.upperBound)))
    }

    mutating func share() throws(_ArbitraryError) -> Double {
        do throws(Random.Error) { return try fraction() } catch { throw .random(error) }
    }
}
