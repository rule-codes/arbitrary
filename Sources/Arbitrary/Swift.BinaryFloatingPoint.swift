extension Swift::BinaryFloatingPoint {

    var coarser: some Swift.Sequence<Self> {
        let places = Exponent(significandWidth) - exponent
        let most = Swift.min(places, Self.greatestFiniteMagnitude.exponent + 1)
        return sequence(first: Exponent.zero) { $0 + 1 }.lazy.prefix { $0 < most }.flatMap { places in
            let scale = Self(sign: .plus, exponent: places, significand: 1)
            return [
                (self * scale).rounded(.towardZero) / scale,
                (self * scale).rounded(.awayFromZero) / scale,
            ]
        }
    }
}
