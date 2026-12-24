public import Buffer
public import Buffer_Linear
public import Heap
public import Index
public import Memory
public import Storage
public import Store

@_documentation(visibility: public)
@frozen
public struct __HeapDoubleEnded<S: ~Copyable>: ~Copyable {

    @usableFromInline
    package var column: S

    @inlinable
    package init(ordered column: consuming S) { self.column = column }
}

extension __HeapDoubleEnded: Copyable where S: Copyable {}
extension __HeapDoubleEnded: Sendable where S: Sendable & ~Copyable {}

extension __HeapDoubleEnded where S: ~Copyable, S: Store.`Protocol` & Buffer.`Protocol` {

    @inlinable
    public var count: Index<S.Element>.Count { column.count }

    @inlinable
    public var isEmpty: Bool { column.isEmpty }

    @inlinable
    public var min: S.Element {
        _read {
            precondition(!column.isEmpty)
            yield column[0]
        }
    }

    @inlinable
    public func forEach(_ body: (borrowing S.Element) -> Void) {
        column.visit(body)
    }
}

extension __HeapDoubleEnded
where
    S: ~Copyable,
    S: Store.`Protocol` & Buffer.`Protocol`,
    S.Element: Swift::Comparable
{

    @inlinable
    public init(column: consuming S) {
        self.init(ordered: column)
        order()
    }

    @inlinable
    public var max: S.Element {
        _read {
            precondition(!column.isEmpty)
            yield column[slot(place(of: .back))]
        }
    }

    @inlinable
    public mutating func pop(from position: Buffer.Position) -> S.Element? {
        let n = Int(clamping: count)
        if n == 0 { return nil }
        let place = place(of: position)
        if place < n - 1 { column.swapAt(slot(place), slot(n - 1)) }
        let element = column.move(at: slot(n - 1))
        lower(from: place, over: n - 1)
        return element
    }

    @inlinable
    public mutating func replace(
        at position: Buffer.Position,
        with element: consuming S.Element
    ) -> S.Element {
        precondition(!column.isEmpty)
        let place = place(of: position)
        swap(&column[slot(place)], &element)
        if place > 0, column[slot(place)] < column[slot(0)] {
            column.swapAt(slot(place), slot(0))
        }
        lower(from: place, over: Int(clamping: count))
        return element
    }

    @inlinable
    public mutating func removeAll<Failure: Swift::Error>(
        where shouldBeRemoved: (borrowing S.Element) throws(Failure) -> Bool
    ) throws(Failure) {
        let n = Int(clamping: count)
        var kept = 0
        do throws(Failure) {
            for k in 0..<n where try !shouldBeRemoved(column[slot(k)]) {
                if kept < k { column.swapAt(slot(kept), slot(k)) }
                kept += 1
            }
        } catch {
            order()
            throw error
        }
        if kept == n { return }
        for k in (kept..<n).reversed() { _ = column.move(at: slot(k)) }
        order()
    }
}

extension __HeapDoubleEnded
where
    S: ~Copyable,
    S: Store.`Protocol` & Buffer.`Protocol`,
    S.Element: Swift::Comparable
{

    @inlinable
    package func slot(_ k: Int) -> Index<S.Element> {
        Index(Ordinal(UInt(k)))
    }

    @inlinable
    package func end(of k: Int) -> Buffer.Position {
        (k + 1).leadingZeroBitCount.isMultiple(of: 2) ? .back : .front
    }

    @inlinable
    package func place(of position: Buffer.Position) -> Int {
        let n = Int(clamping: count)
        return switch position {
        case .front: 0
        case .back where n < 3: Swift.max(n - 1, 0)
        case .back: precedes(2, 1, toward: .back) ? 2 : 1
        }
    }

    @inlinable
    package func precedes(_ i: Int, _ j: Int, toward end: Buffer.Position) -> Bool {
        switch end {
        case .front: column[slot(i)] < column[slot(j)]
        case .back: column[slot(j)] < column[slot(i)]
        }
    }

    @inlinable
    package mutating func raise(from k: Int) {
        guard k > 0 else { return }
        let parent = (k - 1) / 2
        var child = k
        var end = end(of: k)
        if precedes(parent, k, toward: end) {
            column.swapAt(slot(parent), slot(k))
            child = parent
            end = self.end(of: parent)
        }
        while child > 2 {
            let grandparent = (child - 3) / 4
            guard precedes(child, grandparent, toward: end) else { return }
            column.swapAt(slot(child), slot(grandparent))
            child = grandparent
        }
    }

    @inlinable
    package mutating func lower(from k: Int, over n: Int) {
        let end = end(of: k)
        var top = k
        while 2 * top + 1 < n {
            let child = 2 * top + 1
            let grandchild = 2 * child + 1
            var first = grandchild + 3 < n ? grandchild : child
            if first == child, child + 1 < n, precedes(child + 1, child, toward: end) { first = child + 1 }
            for k in grandchild..<Swift.max(grandchild, Swift.min(grandchild + 4, n))
            where k != first && precedes(k, first, toward: end) {
                first = k
            }
            guard precedes(first, top, toward: end) else { return }
            column.swapAt(slot(first), slot(top))
            if first < grandchild { return }
            let parent = (first - 1) / 2
            if precedes(parent, first, toward: end) { column.swapAt(slot(parent), slot(first)) }
            top = first
        }
    }

    @inlinable
    package mutating func order() {
        let n = Int(clamping: count)
        if n < 2 { return }
        for k in (0..<n / 2).reversed() { lower(from: k, over: n) }
    }

    @inlinable
    package mutating func order(after old: Int) {
        let n = Int(clamping: count)
        let depth = Int.bitWidth - n.leadingZeroBitCount
        if (n - old) * depth < 2 * n {
            for k in old..<n { raise(from: k) }
        } else {
            order()
        }
    }
}

extension __HeapDoubleEnded where S: ~Copyable {

    @inlinable
    public init<E: ~Copyable, Resource: Memory.Growable & ~Copyable>(
        minimumCapacity: Index<E>.Count = Index<E>.Count(4)
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        self.init(ordered: S(minimumCapacity: minimumCapacity))
    }

    @inlinable
    public init<E: Swift::Comparable, Resource: Memory.Growable & ~Copyable>(
        _ elements: some Swift::Sequence<E>
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        self.init(minimumCapacity: Index<E>.Count(UInt(elements.underestimatedCount)))
        push(contentsOf: elements)
    }

    @inlinable
    public func clone<E, Resource: Memory.Growable & ~Copyable>() -> Self
    where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        Self(ordered: column.clone())
    }

    @inlinable
    public mutating func reserve<E: ~Copyable, Resource: Memory.Growable & ~Copyable>(
        minimum: Index<E>.Count
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        column.reserve(minimum: minimum)
    }

    @inlinable
    public mutating func push<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        _ element: consuming E
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        column.append(element)
        raise(from: Int(clamping: count) - 1)
    }

    @inlinable
    public mutating func push<
        E: Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        contentsOf elements: some Swift::Sequence<E>
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        let old = Int(clamping: count)
        for element in elements { column.append(element) }
        order(after: old)
    }

    @inlinable
    public mutating func push<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        contentsOf elements: consuming S
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        let old = Int(clamping: count)
        elements.drain { column.append($0) }
        order(after: old)
    }
}
