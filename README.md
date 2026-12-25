# arbitrary

Use this package to describe how a test value is made from a seed, and to reduce a value that fails to a smaller one that still fails.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/arbitrary", branch: "main")`
- `.product(name: "Arbitrary", package: "arbitrary")`

## Products

- `Arbitrary` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Arbitrary

- `Arbitrary` (struct)
- `Arbitrary.Draw` (struct)
- `Arbitrary.Search` (struct)

## Use

```swift
let orders = Arbitrary(
    Arbitrary<Int>.integer(in: 0...1_000),
    Arbitrary<String>.text(0...20)
).array(0...10)

let draw = try orders.draw(seed: 42)
let search = draw.smallest { orders in orders.contains { $0.0 > 99 } }
// search.value is [(100, "")]
```

An `Arbitrary` describes how a value is made and holds none. The same seed gives the same value on every platform.

| To make | Write |
|---|---|
| An integer, a floating-point number, a Boolean value | `.integer(in:)`, `.number(in:)`, `.boolean` |
| A character, a text | `.character(in:)`, `.ascii`, `.scalar(in:)`, `.text(of:_:)` |
| A given value, one of several values | `.constant(_:)`, `.element(of:)` |
| Several values as one | `Arbitrary(_:_:)`, with as many as you like |
| One of several kinds, by weight | `.choice(_:)` |
| A changed or a selected value | `map`, `compactMap(attempts:_:)`, `filter(attempts:_:)` |
| A collection of a stated length | `array(_:)`, `set(_:attempts:)`, `dictionary(_:attempts:)` |
| A value or none | `optional()` |
| Anything else | `Arbitrary { source in … }`, which returns a `Draw` |

A draw throws `.exhausted(attempts:)` when a filter, a set or a dictionary finds nothing in its attempts, and `.empty` when there is nothing to choose from.

## Reducing

A `Draw` is a value with the smaller ones it can be replaced by, each a `Draw` again. `smallest(within:where:)` follows them for as long as the condition holds. It takes the first smaller value that still fails, and stops when none does or after 10,000 steps; `isFinished` says which. The result is the smallest that one more step cannot improve, which need not be the smallest of all.

| Value | Grows smaller |
|---|---|
| An integer | toward zero, or the end of its range nearest to zero |
| A floating-point number | toward a whole number, then toward zero; else toward a fraction with fewer binary places |
| An element, a character | toward the first |
| A choice | to an earlier option, then as the option does |
| A collection | by losing elements down to its least length, then element by element |
| An optional | to `nil`, then as its value does |
| A mapped, filtered or combined value | as what it is made of |

For a test that is asynchronous, drive the search yourself:

```swift
var search = Arbitrary.Search(draw)
while let candidate = search.candidate {
    if await fails(candidate) { search.accept() } else { search.reject() }
}
```
