public import Cardinal
public import Random

public struct Arbitrary<Value>: Sendable {
    let make: @Sendable (inout Random.Seeded) throws(Error) -> Draw

    public init(_ make: @escaping @Sendable (inout Random.Seeded) throws(Error) -> Draw) {
        self.make = make
    }
}

extension Arbitrary {

    public typealias Error = _ArbitraryError
}

extension Arbitrary {

    public func draw(seed: UInt64) throws(Error) -> Draw {
        var source = Random.Seeded(seed: seed)
        return try make(&source)
    }

    public func draw(using generator: inout some Random.Generator) throws(Error) -> Draw {
        try draw(seed: generator.drawn { source throws(Random.Error) in try source.word() })
    }
}

extension Arbitrary {

    public func map<Mapped>(_ transform: @escaping @Sendable (Value) -> Mapped) -> Arbitrary<Mapped> {
        Arbitrary<Mapped> { [make] source throws(Error) in
            try make(&source).map(transform)
        }
    }

    public func compactMap<Mapped>(
        attempts: Cardinal = 100,
        _ transform: @escaping @Sendable (Value) -> Mapped?
    ) -> Arbitrary<Mapped> {
        Arbitrary<Mapped> { [make] source throws(Error) in
            var tried = Cardinal.zero
            while tried < attempts {
                if let mapped = try make(&source).compactMap(transform) { return mapped }
                tried = tried.add.saturating(.one)
            }
            throw .exhausted(attempts: attempts)
        }
    }

    public func filter(
        attempts: Cardinal = 100,
        _ isIncluded: @escaping @Sendable (Value) -> Bool
    ) -> Self {
        compactMap(attempts: attempts) { isIncluded($0) ? $0 : nil }
    }

    public func optional() -> Arbitrary<Value?> {
        Arbitrary<Value?> { [make] source throws(Error) in
            try source.whole(in: 0...3) == 0
                ? Arbitrary<Value?>.Draw(nil)
                : Arbitrary<Value?>.Draw(optional: try make(&source))
        }
    }
}

extension Arbitrary {

    public init<each Part>(_ part: repeat Arbitrary<each Part>) where Value == (repeat each Part) {
        self.init { source throws(Error) in
            Draw(repeat try (each part).make(&source))
        }
    }

    public static func constant(_ value: Value) -> Self where Value: Sendable {
        Self { _ throws(Error) in Draw(value) }
    }

    public static func element(of values: some Swift.Sequence<Value>) -> Self where Value: Sendable {
        let values = Array(values)
        return Self { source throws(Error) in
            guard let last = values.indices.last else { throw .empty }
            return Arbitrary<Int>.Draw(whole: try source.whole(in: 0...last), toward: 0).map { values[$0] }
        }
    }

    public static func choice(_ options: Self...) -> Self {
        choice(options.map { (weight: 1, option: $0) })
    }

    public static func choice(_ options: [(weight: Cardinal, option: Self)]) -> Self {
        var total = UInt128.zero
        var entries: [(end: UInt128, option: Self)] = []
        entries.reserveCapacity(options.count)
        for (weight, option) in options where weight > .zero {
            total += UInt128(UInt(weight))
            entries.append((end: total, option: option))
        }
        return Self { [total, entries] source throws(Error) in
            guard total > 0,
                case let drawn = try source.whole(in: 0...(total - 1)),
                let chosen = entries.firstIndex(where: { drawn < $0.end })
            else { throw .empty }
            let earlier = entries[..<chosen]
            let start = source
            let draw = try entries[chosen].option.make(&source)
            return Draw(draw.value) {
                let replaced = earlier.lazy.compactMap { entry -> Draw? in
                    var source = start
                    do throws(Error) { return try entry.option.make(&source) } catch { return nil }
                }
                return AnySequence([AnySequence(replaced), draw.smaller].joined())
            }
        }
    }
}

extension Arbitrary {

    public func array(_ count: ClosedRange<Cardinal>) -> Arbitrary<[Value]> {
        Arbitrary<[Value]> { [make] source throws(Error) in
            let size = try source.count(in: count)
            var parts: [Draw] = []
            while parts.count < size { parts.append(try make(&source)) }
            return Arbitrary<[Value]>.Draw(parts, least: count.lowerBound)
        }
    }

    public func set(
        _ count: ClosedRange<Cardinal>,
        attempts: Cardinal = 100
    ) -> Arbitrary<Set<Value>> where Value: Hashable & SendableMetatype {
        distinct(count, attempts: attempts, by: { $0 }, whole: { Set($0) })
    }

    public func dictionary<Key: Hashable & SendableMetatype, Item>(
        _ count: ClosedRange<Cardinal>,
        attempts: Cardinal = 100
    ) -> Arbitrary<[Key: Item]> where Value == (Key, Item) {
        distinct(
            count,
            attempts: attempts,
            by: { $0.0 },
            whole: { Dictionary($0, uniquingKeysWith: { first, _ in first }) }
        )
    }

    func distinct<Key: Hashable & SendableMetatype, Whole: Swift.Collection & SendableMetatype>(
        _ count: ClosedRange<Cardinal>,
        attempts: Cardinal,
        by key: @escaping @Sendable (Value) -> Key,
        whole: @escaping @Sendable ([Value]) -> Whole
    ) -> Arbitrary<Whole> {
        Arbitrary<Whole> { [make] source throws(Error) in
            let size = try source.count(in: count)
            var parts: [Draw] = []
            var keys: Set<Key> = []
            var tried = Cardinal.zero
            while parts.count < size, tried < attempts {
                let part = try make(&source)
                if keys.insert(key(part.value)).inserted {
                    parts.append(part)
                    tried = .zero
                } else {
                    tried = tried.add.saturating(.one)
                }
            }
            let draw = Arbitrary<[Value]>.Draw(parts, least: count.lowerBound).compactMap { values in
                let made = whole(values)
                return made.count == values.count ? made : nil
            }
            guard parts.count >= Int(clamping: count.lowerBound), let draw else {
                throw .exhausted(attempts: attempts)
            }
            return draw
        }
    }
}
