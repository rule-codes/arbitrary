extension Arbitrary<Character> {

    public static func character(in range: ClosedRange<Unicode.Scalar>) -> Self {
        Arbitrary<Unicode.Scalar>.scalar(in: range).map { Character($0) }
    }

    public static var ascii: Self {
        element(
            of: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 !\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"
        )
    }
}
