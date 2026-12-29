# arbitrary

Use this package to describe how a test value is made from a seed, and to reduce a value that fails to a smaller one that still fails.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/arbitrary", branch: "main")`
- `.product(name: "Arbitrary", package: "arbitrary")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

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
- `Arbitrary.Error` (typealias)
- `Arbitrary.Search` (struct)

## Left out

- The smallest value of all that still fails: `smallest(within:where:)` takes the first smaller value that still fails and goes on from there, so its result is the smallest that one more step cannot improve. It also stops after 10,000 steps unless the caller states another limit.
