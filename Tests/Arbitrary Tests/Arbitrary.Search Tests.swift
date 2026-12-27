import Arbitrary
import Testing

@Suite
struct `Arbitrary.Search Tests` {

    @Test
    func `the search offers the target first and then steps back`() {
        var search = Arbitrary<Int>.Search(.init(whole: 8, toward: 0))
        var offered: [Int] = []
        while let candidate = search.candidate {
            offered.append(candidate)
            search.reject()
        }
        #expect(offered == [0, 4, 6, 7])
        #expect(search.value == 8)
        #expect(search.steps == 4)
        #expect(search.isFinished)
    }

    @Test
    func `an accepted candidate becomes the value`() {
        var search = Arbitrary<Int>.Search(.init(whole: 8, toward: 0))
        search.reject()
        search.accept()
        #expect(search.value == 4)
        #expect(search.candidate == 0)
        #expect(search.steps == 2)
        #expect(!search.isFinished)
    }

    @Test
    func `the search stops at its limit and says that it did not finish`() {
        let endless = Arbitrary<Int>.Draw(0) { CollectionOfOne($0 + 1) }
        var search = endless.smallest(within: 25) { _ in true }
        #expect(search.value == 25)
        #expect(search.steps == 25)
        #expect(search.candidate == nil)
        #expect(!search.isFinished)
        search.accept()
        search.reject()
        #expect(search.value == 25)
        #expect(search.steps == 25)
    }

    @Test
    func `a value with nothing smaller is finished at once`() {
        let search = Arbitrary<Int>.Search(.init(3), within: 0)
        #expect(search.candidate == nil)
        #expect(search.isFinished)
    }
}
