public import Cardinal

extension Arbitrary {

    public struct Search {
        public private(set) var value: Value

        public private(set) var steps: Cardinal

        private let limit: Cardinal

        private var next: Draw?

        private var rest: AnySequence<Draw>.Iterator

        public init(_ failing: Draw, within limit: Cardinal = 10_000) {
            self.value = failing.value
            self.steps = .zero
            self.limit = limit
            self.rest = failing.smaller.makeIterator()
            self.next = rest.next()
        }
    }
}

extension Arbitrary.Search {

    public var isFinished: Bool { next == nil }

    public var candidate: Value? { steps < limit ? next?.value : nil }

    public mutating func accept() {
        guard steps < limit, let accepted = next else { return }
        value = accepted.value
        rest = accepted.smaller.makeIterator()
        reject()
    }

    public mutating func reject() {
        guard steps < limit, next != nil else { return }
        steps = steps.add.saturating(.one)
        next = rest.next()
    }
}
