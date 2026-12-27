import Random

extension Random.Generator {

    @inline(__always)
    mutating func drawn<Value>(
        _ draw: (inout Self) throws(Random.Error) -> Value
    ) throws(_ArbitraryError) -> Value {
        do throws(Random.Error) { return try draw(&self) } catch { throw .random(error) }
    }
}
