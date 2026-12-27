extension Arbitrary where Value: FixedWidthInteger {

    struct Halves {
        var rest: Value
    }
}

extension Arbitrary.Halves: Swift.Sequence, IteratorProtocol {

    mutating func next() -> Value? {
        guard rest > 0 else { return nil }
        defer { rest >>= 1 }
        return rest
    }
}
