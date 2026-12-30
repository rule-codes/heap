import Cardinal
import Heap_Double_Ended
import Tagged
import Testing

@Suite
struct `__HeapDoubleEnded Capacity Tests` {
    @Test
    func `init and reserve refuse a capacity whose bytes do not fit`() {
        #expect(throws: (any Swift.Error).self) { _ = try Heap<Int>.DoubleEnded(minimumCapacity: .init(Tagged<Int, Cardinal>(UInt.max))).count }
        var heap = Heap<Int>.DoubleEnded()
        #expect(throws: (any Swift.Error).self) { heap.reserve(minimum: try .init(Tagged<Int, Cardinal>(UInt.max))) }
    }
}
