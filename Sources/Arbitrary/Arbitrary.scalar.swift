extension Arbitrary<Unicode.Scalar> {

    public static func scalar(in range: ClosedRange<Unicode.Scalar>) -> Self {
        let lowest = range.lowerBound.value
        let highest = range.upperBound.value
        let gap: UInt32 = lowest < 0xD800 && highest > 0xDFFF ? 0x800 : 0
        return Arbitrary<UInt32>.integer(in: 0...(highest - lowest - gap)).map { offset in
            let value = lowest + offset
            return Unicode.Scalar(value < 0xD800 ? value : value + gap) ?? range.lowerBound
        }
    }
}
