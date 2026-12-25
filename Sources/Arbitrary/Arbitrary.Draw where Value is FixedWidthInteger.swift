extension Arbitrary.Draw where Value: FixedWidthInteger {

    public init(whole value: Value, toward target: Value) {
        self.init(value) { value in
            let distance = Value.Magnitude(
                truncatingIfNeeded: value > target ? value &- target : target &- value
            )
            return sequence(first: distance) { $0 / 2 }.lazy.prefix { $0 > 0 }.map { step in
                let step = Value(truncatingIfNeeded: step)
                return value > target ? value &- step : value &+ step
            }
        }
    }
}
