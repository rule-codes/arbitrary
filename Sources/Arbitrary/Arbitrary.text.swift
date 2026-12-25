public import Cardinal

extension Arbitrary<String> {

    public static func text(
        of characters: Arbitrary<Character> = .ascii,
        _ count: ClosedRange<Cardinal>
    ) -> Self {
        characters.array(count).map { String($0) }
    }
}
