extension Swift::BinaryFloatingPoint {

    static var scales: some Swift.Sequence<Self> { sequence(first: 1) { $0 + $0 } }

    var coarser: some Swift.Sequence<Self> {
        Self.scales.lazy.prefix { (self * $0).rounded(.towardZero) != self * $0 }.flatMap { scale in
            [
                (self * scale).rounded(.towardZero) / scale,
                (self * scale).rounded(.awayFromZero) / scale,
            ]
        }
    }
}
