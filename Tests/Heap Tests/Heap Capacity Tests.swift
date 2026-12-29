import Cardinal
import Heap
import Tagged
import Testing

extension `Heap Tests`.Unit {
    @Test
    func `init refuses a capacity whose bytes do not fit`() {
        #expect(throws: (any Swift.Error).self) { _ = try Heap<Int>(minimumCapacity: .init(Tagged<Int, Cardinal>(UInt.max))).count }
    }
}
