extension Arbitrary where Value: BinaryFloatingPoint & Sendable {

    public static func number(in range: ClosedRange<Value>) -> Self {
        precondition(range.lowerBound.isFinite && range.upperBound.isFinite, "a range of numbers has finite ends")
        return Self { source throws(Error) in
            let share = Value(try source.share())
            let value = range.lowerBound * (1 - share) + range.upperBound * share
            return Draw(
                number: Swift.min(Swift.max(value, range.lowerBound), range.upperBound),
                in: range
            )
        }
    }
}
