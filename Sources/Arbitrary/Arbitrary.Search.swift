public import Cardinal

extension Arbitrary {

    public struct Search {
        public private(set) var value: Value

        public private(set) var steps: Cardinal

        public private(set) var isFinished: Bool

        private let limit: Cardinal

        private var next: Draw?

        private var rest: AnySequence<Draw>.Iterator

        public init(_ failing: Draw, within limit: Cardinal = 10_000) {
            self.value = failing.value
            self.steps = .zero
            self.isFinished = false
            self.limit = limit
            self.rest = failing.smaller.makeIterator()
            self.next = nil
            advance()
        }
    }
}

extension Arbitrary.Search {

    public var candidate: Value? { next?.value }

    public mutating func accept() {
        guard let accepted = next else { return }
        steps += .one
        value = accepted.value
        rest = accepted.smaller.makeIterator()
        advance()
    }

    public mutating func reject() {
        guard next != nil else { return }
        steps += .one
        advance()
    }

    private mutating func advance() {
        let following = rest.next()
        isFinished = following == nil
        next = steps < limit ? following : nil
    }
}
