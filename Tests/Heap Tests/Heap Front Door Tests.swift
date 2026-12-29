import Cardinal
import Heap
import Tagged
import Testing

extension `Heap Tests`.Integration {
    @Test
    func `canonical front door uses the growable linear column`() {
        let capacity = Tagged<Int, Cardinal>(_unchecked: Cardinal(UInt(4)))
        var heap = Heap::Heap<Int>(minimumCapacity: .init(clamping: capacity))
        heap.push(7)
        heap.push(2)
        heap.push(5)

        #expect(heap.pop() == 2)
        #expect(heap.pop() == 5)
        #expect(heap.pop() == 7)
        #expect(heap.pop() == nil)
    }
}
