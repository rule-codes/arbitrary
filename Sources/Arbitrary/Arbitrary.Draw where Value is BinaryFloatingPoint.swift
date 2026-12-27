extension Arbitrary.Draw where Value: BinaryFloatingPoint {

    public init(number value: Value, in range: ClosedRange<Value>) {
        let target = Swift.min(Swift.max(0, range.lowerBound), range.upperBound)
        self.init(value) { value -> AnySequence<Value> in
            guard value.isFinite, target.isFinite, value != target else { return AnySequence(EmptyCollection()) }
            let candidates =
                value.rounded(.towardZero) == value
                ? AnySequence(
                    Value.scales.lazy
                        .map { (value / 2 - target / 2) / $0 }
                        .prefix { $0.magnitude >= 0.5 }
                        .map { (value - $0).rounded(value > target ? .down : .up) }
                )
                : AnySequence(value.coarser)
            return AnySequence(
                [
                    AnySequence(CollectionOfOne(target)),
                    AnySequence(candidates.lazy.filter { $0 != value && $0 != target && range.contains($0) }),
                ].joined()
            )
        }
    }
}
