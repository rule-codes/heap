import Buffer_Test_Support
import Heap_Double_Ended
import Index
import Testing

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

private final class Tally {
    var ended: [Int] = []
}

private struct Token: ~Copyable, Swift::Comparable {
    let priority: Int
    let tally: Tally
    deinit { tally.ended.append(priority) }

    static func < (lhs: borrowing Self, rhs: borrowing Self) -> Bool {
        lhs.priority < rhs.priority
    }
    static func == (lhs: borrowing Self, rhs: borrowing Self) -> Bool {
        lhs.priority == rhs.priority
    }
}

private struct Ticket {
    let priority: Int
    let id: Int
}

extension Ticket: Swift::Comparable {
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.priority < rhs.priority }
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.priority == rhs.priority }
}

private final class Counter {
    var comparisons = 0
}

private struct Counted {
    let value: UInt64
    let counter: Counter
}

extension Counted: Swift::Comparable {
    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.counter.comparisons += 1
        return lhs.value < rhs.value
    }
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.value == rhs.value }
}

extension Swift::Array where Element: Swift::Comparable {
    fileprivate var isOrdered: Bool {
        indices.allSatisfy { k in
            var ancestor = k
            while ancestor > 0 {
                ancestor = (ancestor - 1) / 2
                let level = Int.bitWidth - 1 - (ancestor + 1).leadingZeroBitCount
                let isWrong = level.isMultiple(of: 2) ? self[k] < self[ancestor] : self[ancestor] < self[k]
                if isWrong { return false }
            }
            return true
        }
    }
}

extension __HeapDoubleEnded where S: ~Copyable, S: Store.`Protocol` & Buffer.`Protocol`, S.Element: Swift::Comparable & Copyable {
    fileprivate var layout: [S.Element] {
        var layout: [S.Element] = []
        forEach { layout.append($0) }
        return layout
    }
}

private func arrays(length: Int, values: Int) -> [[Int]] {
    (0..<length).reduce([[]]) { arrays, _ in
        arrays.flatMap { array in (0..<values).map { array + [$0] } }
    }
}

@Suite
struct `__HeapDoubleEnded Tests` {
    @Test
    func `min and max read the least and the greatest element`() {
        let heap = Heap<Int>.DoubleEnded([42, 3, 25, 7, 3, 19])
        let (count, minimum, maximum) = (heap.count, heap.min, heap.max)
        #expect(count == Index<Int>.Count(6))
        #expect(minimum == 3)
        #expect(maximum == 42)
    }

    @Test
    func `pop from either end gives ascending and descending order`() {
        let values = [42, 3, 25, 7, 3, 19]
        var ascending = Heap<Int>.DoubleEnded(values)
        var descending = Heap<Int>.DoubleEnded()
        for value in values { descending.push(value) }
        var up: [Int] = []
        while let next = ascending.pop(from: .front) { up.append(next) }
        var down: [Int] = []
        while let next = descending.pop(from: .back) { down.append(next) }
        #expect(up == [3, 3, 7, 19, 25, 42])
        #expect(down == [42, 25, 19, 7, 3, 3])
    }

    @Test
    func `replace gives the old element back and keeps the count`() {
        var heap = Heap<Int>.DoubleEnded([5, 1, 9, 4])
        let least = heap.replace(at: .front, with: 10)
        let greatest = heap.replace(at: .back, with: 0)
        let (count, elements, ordered) = (heap.count, heap.layout.sorted(), heap.layout.isOrdered)
        #expect(least == 1)
        #expect(greatest == 10)
        #expect(count == Index<Int>.Count(4))
        #expect(elements == [0, 4, 5, 9])
        #expect(ordered)
    }

    @Test
    func `removeAll(where:) removes exactly the elements that hold the test`() {
        var heap = Heap<Int>.DoubleEnded(0..<50)
        heap.removeAll { $0.isMultiple(of: 3) }
        let (elements, ordered) = (heap.layout.sorted(), heap.layout.isOrdered)
        #expect(elements == (0..<50).filter { !$0.isMultiple(of: 3) })
        #expect(ordered)
        heap.removeAll { _ in false }
        let kept = heap.layout.sorted()
        #expect(kept == elements)
        heap.removeAll { _ in true }
        let empty = heap.isEmpty
        #expect(empty)
    }

    @Test
    func `removeAll(where:) that throws removes nothing and keeps the heap order`() {
        struct Stop: Swift::Error {}
        var heap = Heap<Int>.DoubleEnded(0..<50)
        #expect(throws: Stop.self) {
            try heap.removeAll { element throws(Stop) in
                if element == 40 { throw Stop() }
                return element.isMultiple(of: 3)
            }
        }
        let (elements, ordered) = (heap.layout.sorted(), heap.layout.isOrdered)
        #expect(elements == Array(0..<50))
        #expect(ordered)
    }

    @Test
    func `a clone has the same layout and is unchanged when the original is`() {
        var heap = Heap<Int>.DoubleEnded([42, 3, 25, 7, 3, 19])
        let layout = heap.layout
        let clone = heap.clone()
        _ = heap.pop(from: .back)
        heap.push(1)
        let kept = clone.layout
        #expect(kept == layout)
    }

    @Test
    func `reserve keeps the elements and their layout`() {
        var heap = Heap<Int>.DoubleEnded([42, 3, 25, 7, 3, 19])
        let layout = heap.layout
        heap.reserve(minimum: .init(clamping: 1_000))
        let kept = heap.layout
        #expect(kept == layout)
    }

    @Test
    func `~Copyable elements build, push, replace, leave and are removed`() {
        var column = Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Job>>.Linear(minimumCapacity: .init(clamping: 4))
        for priority in [5, 1, 9, 7, 3] { column.append(Job(priority)) }
        var heap = Heap<Job>.DoubleEnded(column: column)
        var more = Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Job>>.Linear(minimumCapacity: .init(clamping: 4))
        for priority in [8, 0, 6] { more.append(Job(priority)) }
        heap.push(contentsOf: more)
        heap.push(Job(2))
        let (minimum, maximum) = (heap.peek(at: .front) { $0.priority }, heap.peek(at: .back) { $0.priority })
        var layout: [Int] = []
        heap.forEach { layout.append($0.priority) }
        #expect(minimum == 0)
        #expect(maximum == 9)
        #expect(layout.isOrdered)
        let replaced: Int? = if let job = heap.replace(at: .back, with: Job(4)) { job.priority } else { nil }
        #expect(replaced == 9)
        heap.removeAll { $0.priority.isMultiple(of: 2) }
        var priorities: [Int] = []
        while let job = heap.pop(from: .back) { priorities.append(job.priority) }
        #expect(priorities == [7, 5, 3, 1])
    }

    @Test
    func `sifting never loses or repeats an element`() {
        let tally = Tally()
        do {
            var column = Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Token>>.Linear(minimumCapacity: .init(clamping: 4))
            for k in 0..<200 { column.append(Token(priority: (k * 73) % 200, tally: tally)) }
            var heap = Heap<Token>.DoubleEnded(column: column)
            for k in 200..<300 { heap.push(Token(priority: k, tally: tally)) }
            for k in 0..<100 { _ = heap.pop(from: k.isMultiple(of: 2) ? .front : .back) }
            let held = heap.count
            #expect(held == Index<Token>.Count(200))
            #expect(tally.ended.count == 100)
        }
        #expect(tally.ended.sorted() == Array(0..<300))
    }

    @Test
    func `an empty heap gives nothing from either end`() {
        var heap = Heap<Int>.DoubleEnded()
        #expect(heap.pop(from: .front) == nil)
        #expect(heap.pop(from: .back) == nil)
        heap.removeAll { _ in true }
        heap.push(contentsOf: [])
        let (empty, count, elements) = (heap.isEmpty, heap.count, heap.layout)
        #expect(empty)
        #expect(count == Index<Int>.Count(0))
        #expect(elements.isEmpty)
    }

    @Test(arguments: [Buffer<Int>.Position.front, .back])
    func `one element is both least and greatest`(position: Buffer<Int>.Position) {
        var heap = Heap<Int>.DoubleEnded([17])
        let (minimum, maximum) = (heap.min, heap.max)
        #expect(minimum == 17)
        #expect(maximum == 17)
        #expect(heap.replace(at: position, with: 4) == 17)
        #expect(heap.pop(from: position) == 4)
        #expect(heap.pop(from: position) == nil)
    }

    @Test
    func `two elements trade places when a replacement passes the other`() {
        var heap = Heap<Int>.DoubleEnded([2, 1])
        #expect(heap.replace(at: .front, with: 3) == 1)
        let (minimum, maximum) = (heap.min, heap.max)
        #expect(minimum == 2)
        #expect(maximum == 3)
        #expect(heap.replace(at: .back, with: 0) == 3)
        #expect(heap.pop(from: .back) == 2)
        #expect(heap.pop(from: .back) == 0)
    }

    @Test
    func `elements with equal priority all leave, each once`() {
        var heap = Heap<Ticket>.DoubleEnded((0..<60).map { Ticket(priority: $0 % 3, id: $0) })
        var priorities: [Int] = []
        var ids: [Int] = []
        while let ticket = heap.pop(from: ids.count.isMultiple(of: 2) ? .front : .back) {
            priorities.append(ticket.priority)
            ids.append(ticket.id)
        }
        #expect(ids.sorted() == Array(0..<60))
        #expect(priorities == (0..<60).map { $0 < 40 ? ($0.isMultiple(of: 2) ? 0 : 2) : 1 })
    }

    @Test
    func `an empty heap has no ends and nothing to replace`() {
        var heap = Heap<Int>.DoubleEnded()
        let (minimum, maximum) = (heap.min, heap.max)
        #expect(minimum == nil)
        #expect(maximum == nil)
        #expect(heap.replace(at: .front, with: 1) == nil)
        #expect(heap.replace(at: .back, with: 1) == nil)
        let empty = heap.isEmpty
        #expect(empty)
    }

    @Test
    func `a sequence that states a negative estimate of its length is built all the same`() {
        struct Estimate: Swift.Sequence {
            var underestimatedCount: Int { -1 }
            func makeIterator() -> Array<Int>.Iterator { [3, 1, 2].makeIterator() }
        }
        var heap = Heap<Int>.DoubleEnded(Estimate())
        #expect((0..<3).map { _ in heap.pop(from: .front) } == [1, 2, 3])
    }

    @Test
    func `every size up to six hundred builds an ordered heap that keeps each element`() {
        var failures: [Int] = []
        for size in 0...600 {
            let array = (0..<size).map { ($0 &* 7919 &+ 3) % 251 }
            let built = Heap<Int>.DoubleEnded(array)
            var grown = Heap<Int>.DoubleEnded()
            grown.push(contentsOf: array)
            for layout in [built.layout, grown.layout] where !layout.isOrdered || layout.sorted() != array.sorted() {
                failures.append(size)
            }
        }
        #expect(failures == [])
    }

    @Test(arguments: [(0, 1), (1, 1), (2, 2), (3, 3), (4, 4), (5, 5), (8, 2)])
    func `every small array builds an ordered heap that gives up both ends`(length: Int, values: Int) {
        var failures: [[Int]] = []
        for array in arrays(length: length, values: values) {
            var heap = Heap<Int>.DoubleEnded(array)
            var model = array.sorted()
            var holds = heap.layout.isOrdered
            while !model.isEmpty {
                let takesLeast = model.count.isMultiple(of: 2)
                let expected = takesLeast ? model.removeFirst() : model.removeLast()
                if heap.pop(from: takesLeast ? .front : .back) != expected || !heap.layout.isOrdered { holds = false }
            }
            if !holds || !heap.isEmpty { failures.append(array) }
        }
        #expect(failures.isEmpty)
    }

    @Test(arguments: [(1, 10), (2, 40), (3, 1000), (4, 3), (5, 1), (6, 100_000)])
    func `mixed operations agree with a sorted array and keep the heap order`(seed: UInt64, values: UInt64) {
        var random = Model.Random(seed: seed)
        var heap = Heap<Int>.DoubleEnded()
        var model: [Int] = []
        var mismatches: [Int] = []

        for step in 0..<1500 {
            let position: Buffer<Int>.Position = random.next().isMultiple(of: 2) ? .front : .back
            let value = Int(random.next() % values)
            var agrees = true
            switch random.next() % 100 {
            case ..<40:
                heap.push(value)
                model.append(value)

            case ..<70:
                let expected = position == .front ? model.first : model.last
                if expected != nil { model.remove(at: position == .front ? 0 : model.index(before: model.endIndex)) }
                agrees = heap.pop(from: position) == expected

            case ..<92:
                if !model.isEmpty {
                    let place = position == .front ? 0 : model.index(before: model.endIndex)
                    agrees = heap.replace(at: position, with: value) == model[place]
                    model[place] = value
                }

            case ..<97:
                let batch = (0..<Int(random.next() % 30)).map { _ in Int(random.next() % values) }
                heap.push(contentsOf: batch)
                model += batch

            default:
                heap.removeAll { $0 % 4 == value % 4 }
                model.removeAll { $0 % 4 == value % 4 }
            }
            model.sort()
            if !model.isEmpty, heap.min != model.first || heap.max != model.last { agrees = false }
            let layout = heap.layout
            if !layout.isOrdered || layout.sorted() != model { agrees = false }
            if !agrees { mismatches.append(step) }
        }
        #expect(mismatches.isEmpty)
    }

    @Test(arguments: [100, 1000, 10_000])
    func `building compares at most three times per element`(length: Int) {
        var random = Model.Random(seed: 7)
        let shuffled = (0..<length).map { _ in random.next() }
        for values in [shuffled, shuffled.sorted(), shuffled.sorted(by: >), shuffled.map { $0 % 2 }] {
            let counter = Counter()
            let heap = Heap<Counted>.DoubleEnded(values.map { Counted(value: $0, counter: counter) })
            let comparisons = counter.comparisons
            let ordered = heap.layout.isOrdered
            #expect(comparisons <= 3 * length)
            #expect(ordered)
        }
    }

    @Test(arguments: [1, 10, 100, 1000])
    func `pushing many compares no more than a rebuild or a climb each`(added: Int) {
        var random = Model.Random(seed: 11)
        let counter = Counter()
        var heap = Heap<Counted>.DoubleEnded(
            (0..<1000).map { _ in Counted(value: random.next(), counter: counter) }
        )
        counter.comparisons = 0
        heap.push(contentsOf: (0..<added).map { Counted(value: UInt64(added - $0), counter: counter) })
        let comparisons = counter.comparisons
        let ordered = heap.layout.isOrdered
        #expect(comparisons <= Swift.min(3 * (1000 + added), 7 * added))
        #expect(ordered)
    }
}
