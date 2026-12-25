extension Arbitrary<Bool> {

    public static var boolean: Self { element(of: [false, true]) }
}
