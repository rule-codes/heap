public import Buffer
public import Buffer_Linear
public import Index
public import Memory
public import Storage
public import Store

@_documentation(visibility: public)
@frozen
public struct __Heap<S: ~Copyable>: ~Copyable {

    @usableFromInline
    package var column: S

    @inlinable
    public init(column: consuming S) { self.column = column }
}

extension __Heap: Copyable where S: Copyable {}
extension __Heap: Sendable where S: Sendable & ~Copyable {}

extension __Heap where S: ~Copyable, S: Store.`Protocol` & Buffer.`Protocol` {

    @inlinable
    public var count: Index<S.Element>.Count { column.count }

    @inlinable
    public var isEmpty: Bool { column.isEmpty }

    @inlinable
    public func peek<Result: ~Copyable>(_ body: (borrowing S.Element) -> Result) -> Result? {
        guard !isEmpty else { return nil }
        return body(column[.zero])
    }
}

extension __Heap where S: ~Copyable, S: Store.`Protocol` & Buffer.`Protocol`, S.Element: Copyable {

    @inlinable
    public var min: S.Element? { peek { $0 } }
}

extension __Heap where S: ~Copyable, S: Store.`Protocol` & Buffer.`Protocol` {

    @inlinable
    public func forEach(_ body: (borrowing S.Element) -> Void) {
        column.visit(body)
    }
}

extension __Heap
where
    S: ~Copyable,
    S: Store.`Protocol` & Buffer.`Protocol`,
    S.Element: Swift::Comparable
{

    @inlinable
    package func slot(_ k: Int) -> Index<S.Element> {
        Index(Ordinal(UInt(bitPattern: k)))
    }

    @inlinable
    package func precedes(_ i: Int, _ j: Int) -> Bool {
        column[slot(i)] < column[slot(j)]
    }

    @inlinable
    package mutating func exchange(_ i: Int, _ j: Int) {
        column.swapAt(slot(i), slot(j))
    }

    @inlinable
    mutating func siftUp(from k: Int) {
        var child = k
        while child > 0 {
            let parent = (child - 1) / 2
            guard precedes(child, parent) else { break }
            exchange(child, parent)
            child = parent
        }
    }

    @inlinable
    mutating func siftDown(over n: Int) {
        var parent = 0
        while true {
            let l = 2 &* parent &+ 1
            let r = l &+ 1
            var smallest = parent
            if l < n, precedes(l, smallest) { smallest = l }
            if r < n, precedes(r, smallest) { smallest = r }
            if smallest == parent { return }
            exchange(parent, smallest)
            parent = smallest
        }
    }

    @inlinable
    public mutating func pop() -> S.Element? {
        guard !isEmpty else { return nil }
        let last = Int(clamping: count) &- 1
        if last > 0 { exchange(0, last) }
        let root = column.move(at: slot(last))
        siftDown(over: last)
        return root
    }
}

extension __Heap where S: ~Copyable {

    @inlinable
    public init<E: ~Copyable, Resource: Memory.Growable & ~Copyable>(
        minimumCapacity: Storage<Memory.Allocator<Resource>>.Contiguous<E>.Capacity = .init(clamping: Index<E>.Count(4))
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        self.init(column: S(minimumCapacity: minimumCapacity))
    }

    @inlinable
    public mutating func push<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        _ element: consuming E
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        column.append(element)

        siftUp(from: Int(clamping: count) &- 1)
    }
}
