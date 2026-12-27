extension Arbitrary<Unicode.Scalar> {

    public static func scalar(in range: ClosedRange<Unicode.Scalar>) -> Self {
        Arbitrary<UInt32>.integer(in: range.lowerBound.ordinal...range.upperBound.ordinal)
            .map { Unicode.Scalar(ordinal: $0) ?? range.lowerBound }
    }
}
