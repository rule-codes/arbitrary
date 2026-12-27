extension Arbitrary where Value: BinaryFloatingPoint & Sendable {

    public static func number(in range: ClosedRange<Value>) -> Self {
        Self { source throws(Error) in
            guard range.lowerBound.isFinite, range.upperBound.isFinite else { throw .infinite }
            let share = try source.share()
            let value = range.lowerBound * Value(1 - share) + range.upperBound * Value(share)
            return Draw(
                number: Swift.min(Swift.max(value, range.lowerBound), range.upperBound),
                in: range
            )
        }
    }
}
