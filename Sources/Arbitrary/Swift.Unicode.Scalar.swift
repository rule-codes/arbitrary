extension Swift::Unicode.Scalar {

    var ordinal: UInt32 { value < 0xD800 ? value : value - 0x800 }

    init?(ordinal: UInt32) {
        self.init(ordinal < 0xD800 ? ordinal : ordinal &+ 0x800)
    }
}
