import Cardinal
import Random

extension Random.Seeded {

    mutating func whole<Integer: FixedWidthInteger>(
        in range: ClosedRange<Integer>
    ) throws(_ArbitraryError) -> Integer {
        try drawn { source throws(Random.Error) in try source.integer(in: range) }
    }

    mutating func count(in range: ClosedRange<Cardinal>) throws(_ArbitraryError) -> Int {
        let least = UInt(range.lowerBound)
        return Int(clamping: try whole(in: least...Swift.max(least, UInt(range.upperBound))))
    }

    mutating func share() throws(_ArbitraryError) -> Double {
        try drawn { source throws(Random.Error) in try source.fraction() }
    }
}
