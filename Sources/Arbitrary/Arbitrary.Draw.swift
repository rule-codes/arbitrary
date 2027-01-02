public import Cardinal

extension Arbitrary {

    public struct Draw {
        public let value: Value

        let reductions: () -> AnySequence<Draw>

        public init(_ value: Value, smaller reductions: @escaping () -> AnySequence<Draw>) {
            self.value = value
            self.reductions = reductions
        }
    }
}

extension Arbitrary.Draw {

    public init(_ value: Value) {
        self.init(value) { AnySequence(EmptyCollection()) }
    }

    public init<Smaller: Swift.Sequence<Value>>(
        _ value: Value,
        reducing reduce: @escaping (Value) -> Smaller
    ) {
        self.init(value) {
            AnySequence(reduce(value).lazy.map { Self($0, reducing: reduce) })
        }
    }

    public var smaller: AnySequence<Self> { reductions() }
}

extension Arbitrary.Draw {

    public func map<Mapped>(_ transform: @escaping (Value) -> Mapped) -> Arbitrary<Mapped>.Draw {
        Arbitrary<Mapped>.Draw(transform(value)) {
            AnySequence(smaller.lazy.map { $0.map(transform) })
        }
    }

    public func compactMap<Mapped>(
        _ transform: @escaping (Value) -> Mapped?
    ) -> Arbitrary<Mapped>.Draw? {
        guard let mapped = transform(value) else { return nil }
        return Arbitrary<Mapped>.Draw(mapped) {
            AnySequence(
                smaller.lazy.flatMap { candidate in
                    if let kept = candidate.compactMap(transform) {
                        AnySequence(CollectionOfOne(kept))
                    } else {
                        AnySequence(candidate.smaller.lazy.compactMap { $0.compactMap(transform) })
                    }
                }
            )
        }
    }

    public init<Wrapped>(optional draw: Arbitrary<Wrapped>.Draw) where Value == Wrapped? {
        self.init(draw.value) {
            AnySequence(
                [
                    AnySequence(CollectionOfOne(Self(nil))),
                    AnySequence(draw.smaller.lazy.map { Self(optional: $0) }),
                ].joined()
            )
        }
    }
}

extension Arbitrary.Draw {

    public init<each Part>(_ part: repeat Arbitrary<each Part>.Draw) where Value == (repeat each Part) {
        self.init((repeat (each part).value)) {
            var count = 0
            func counted<Item>(_: Arbitrary<Item>.Draw) { count += 1 }
            repeat counted(each part)
            return AnySequence(
                (0..<count).lazy.flatMap { position in
                    let rest = (repeat (each part).smaller.makeIterator())
                    return AnySequence(
                        AnyIterator {
                            var offset = 0
                            var ended = false
                            func next<Item>(
                                _ part: Arbitrary<Item>.Draw,
                                _ rest: AnySequence<Arbitrary<Item>.Draw>.Iterator
                            ) -> Arbitrary<Item>.Draw {
                                defer { offset += 1 }
                                guard offset == position else { return part }
                                guard let candidate = rest.next() else {
                                    ended = true
                                    return part
                                }
                                return candidate
                            }
                            let candidate = Self(repeat next(each part, each rest))
                            return ended ? nil : candidate
                        }
                    )
                }
            )
        }
    }

    public init<Element>(
        _ parts: [Arbitrary<Element>.Draw],
        least: Cardinal = 0
    ) where Value == [Element] {
        self.init(parts.map { $0.value }) {
            let room = parts.dropFirst(Int(clamping: UInt(least))).count
            let shorter = Arbitrary<Int>.Halves(rest: room).lazy.flatMap { size in
                stride(from: 0, to: parts.count, by: size).lazy.map { start in
                    var kept = parts
                    kept.removeSubrange(parts.indices.dropFirst(start).prefix(size))
                    return Self(kept, least: least)
                }
            }
            let simpler = parts.enumerated().lazy.flatMap { position, part in
                part.smaller.lazy.map { candidate in
                    var changed = parts
                    changed[position] = candidate
                    return Self(changed, least: least)
                }
            }
            return AnySequence([AnySequence(shorter), AnySequence(simpler)].joined())
        }
    }
}

extension Arbitrary.Draw {

    public func smallest<Failure: Swift.Error>(
        within limit: Cardinal = 10_000,
        where fails: (Value) throws(Failure) -> Bool
    ) throws(Failure) -> Arbitrary.Search {
        var search = Arbitrary.Search(self, within: limit)
        while let candidate = search.candidate {
            if try fails(candidate) { search.accept() } else { search.reject() }
        }
        return search
    }
}
