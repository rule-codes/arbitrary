extension Arbitrary where Value: FixedWidthInteger & Sendable {

    public static func integer(in range: ClosedRange<Value> = Value.min...Value.max) -> Self {
        Self { source throws(Error) in
            Draw(
                whole: try source.whole(in: range),
                toward: Swift.min(Swift.max(0, range.lowerBound), range.upperBound)
            )
        }
    }
}
