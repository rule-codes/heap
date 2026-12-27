import Index
import Testing

@testable import Heap

private struct Job: ~Copyable, Swift::Comparable {
    let priority: Int
    init(_ priority: Int) { self.priority = priority }
}

extension Job {
    static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool {
        lhs.priority < rhs.priority
    }
    static func == (lhs: borrowing Self, rhs: borrowing Self) -> Bool {
        lhs.priority == rhs.priority
    }
}

@Suite
struct `Heap Tests` {
    @Suite struct Unit {}
    @Suite struct `Edge Case` {}
    @Suite struct Integration {}
}

extension `Heap Tests`.Unit {
    @Test
    func `empty heap reports isEmpty and count 0`() {
        let heap = Heap<Int>()
        let empty = heap.isEmpty
        let count = heap.count
        #expect(empty)
        #expect(count == Index<Int>.Count(0))
    }

    @Test
    func `push then pop yields elements in ascending (min-first) order`() {
        var heap = Heap<Int>()
        for value in [42, 3, 25, 7, 3, 19] { heap.push(value) }
        let nonEmpty = !heap.isEmpty
        let count = heap.count
        let minimum = heap.min
        #expect(nonEmpty)
        #expect(count == Index<Int>.Count(6))
        #expect(minimum == 3)

        var drained: [Int] = []
        while let next = heap.pop() { drained.append(next) }
        let empty = heap.isEmpty
        let overDrain = heap.pop()
        #expect(drained == [3, 3, 7, 19, 25, 42])
        #expect(empty)
        #expect(overDrain == nil)
    }

    @Test
    func `min tracks the running minimum as elements arrive`() {
        var heap = Heap<Int>()
        heap.push(9)
        let m0 = heap.min
        #expect(m0 == 9)
        heap.push(4)
        let m1 = heap.min
        #expect(m1 == 4)
        heap.push(8)
        let m2 = heap.min
        #expect(m2 == 4)
        heap.push(1)
        let m3 = heap.min
        #expect(m3 == 1)
        let popped = heap.pop()
        let m4 = heap.min
        #expect(popped == 1)
        #expect(m4 == 4)
    }

    @Test
    func `Copyable elements flow through push, pop, and min`() {
        var heap = Heap<Job>()
        heap.push(Job(5))
        heap.push(Job(1))
        heap.push(Job(3))
        let peeked = heap.peek { $0.priority }
        #expect(peeked == 1)

        var priorities: [Int] = []
        while let job = heap.pop() { priorities.append(job.priority) }
        let empty = heap.isEmpty
        #expect(priorities == [1, 3, 5])
        #expect(empty)
    }
}

extension `Heap Tests`.`Edge Case` {
    @Test
    func `an element equal to those above it stays where it arrives, after one comparison`() {
        final class Counter { var comparisons = 0 }
        struct Counted: Swift.Comparable {
            let counter: Counter
            static func < (_: Self, right: Self) -> Bool {
                right.counter.comparisons += 1
                return false
            }
            static func == (_: Self, _: Self) -> Bool { true }
        }
        let counter = Counter()
        var heap = Heap<Counted>()
        for _ in 0..<32 { heap.push(Counted(counter: counter)) }
        #expect(counter.comparisons == 31)
    }

    @Test
    func `an empty heap has no least element`() {
        var heap = Heap<Int>()
        let (minimum, peeked) = (heap.min, heap.peek { $0 })
        #expect(minimum == nil)
        #expect(peeked == nil)
        #expect(heap.pop() == nil)
    }

    @Test
    func `single element heap: push, min, pop`() {
        var heap = Heap<Int>()
        heap.push(17)
        let count = heap.count
        let minimum = heap.min
        #expect(count == Index<Int>.Count(1))
        #expect(minimum == 17)
        let popped = heap.pop()
        let empty = heap.isEmpty
        #expect(popped == 17)
        #expect(empty)
        let overDrain = heap.pop()
        #expect(overDrain == nil)
    }

    @Test
    func `growth past the initial capacity preserves the heap invariant`() {
        var heap = Heap<Int>(minimumCapacity: Index<Int>.Count(2))

        for value in stride(from: 64, through: 1, by: -1) { heap.push(value) }
        let count = heap.count
        #expect(count == Index<Int>.Count(64))
        var previous = Int.min
        while let next = heap.pop() {
            #expect(next >= previous)
            previous = next
        }
    }
}

extension `Heap Tests`.Unit {
    @Test
    func `forEach visits every element once and leaves the heap unchanged`() {
        var heap = Heap<Int>()
        for value in [42, 3, 25, 7, 3, 19] { heap.push(value) }
        var visited: [Int] = []
        heap.forEach { visited.append($0) }
        #expect(visited.sorted() == [3, 3, 7, 19, 25, 42])
        var drained: [Int] = []
        while let next = heap.pop() { drained.append(next) }
        #expect(drained == [3, 3, 7, 19, 25, 42])
    }
}
