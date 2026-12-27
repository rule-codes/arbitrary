public import Cardinal
public import Random

@frozen
public enum _ArbitraryError: Swift::Error, Hashable {

    case random(Random.Error)

    case exhausted(attempts: Cardinal)

    case empty

    case infinite
}
