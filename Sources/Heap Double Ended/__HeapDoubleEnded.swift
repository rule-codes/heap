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
    public func peek<Result: ~Copyable>(
        at position: Buffer.Position,
        _ body: (borrowing S.Element) -> Result
    ) -> Result? {
        guard !isEmpty else { return nil }
        return body(column[slot(place(of: position))])
    }

    @inlinable
    @inline(__always)
    package func slot(_ k: Int) -> Index<S.Element> {
        Index(Ordinal(UInt(bitPattern: k)))
    }

    @inlinable
    @inline(__always)
    package func precedes(_ i: Int, _ j: Int) -> Bool {
        column[slot(i)] < column[slot(j)]
    }

    @inlinable
    package func place(of position: Buffer.Position) -> Int {
        let last = Int(clamping: count) &- 1
        return switch position {
        case .front: 0
        case .back where last < 2: Swift.max(last, 0)
        case .back: precedes(1, 2) ? 2 : 1
        }
    }
}

extension __HeapDoubleEnded
where
    S: ~Copyable,
    S: Store.`Protocol` & Buffer.`Protocol`,
    S.Element: Swift::Comparable & Copyable
{

    @inlinable
    public var min: S.Element? { peek(at: .front) { $0 } }

    @inlinable
    public var max: S.Element? { peek(at: .back) { $0 } }
}

extension __HeapDoubleEnded where S: ~Copyable {

    @inlinable
    public init<E: ~Copyable & Swift::Comparable, Resource: Memory.Growable & ~Copyable>(
        column: consuming S
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        self.init(ordered: column)
        order()
    }

    @inlinable
    @inline(__always)
    package mutating func exchange<E: ~Copyable & Swift::Comparable, Resource: Memory.Growable & ~Copyable>(
        _ i: Int,
        _ j: Int
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        column.swapAt(slot(i), slot(j))
    }

    @inlinable
    public mutating func pop<E: ~Copyable & Swift::Comparable, Resource: Memory.Growable & ~Copyable>(
        from position: Buffer.Position
    ) -> E? where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        guard !isEmpty else { return nil }
        let last = Int(clamping: count) &- 1
        let place = place(of: position)
        if place < last { exchange(place, last) }
        let element = column.move(at: slot(last))
        lower(from: place)
        return element
    }

    @inlinable
    public mutating func replace<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        at position: Buffer.Position,
        with element: consuming E
    ) -> E? where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        guard !isEmpty else { return nil }
        let place = place(of: position)
        swap(&column[slot(place)], &element)
        if place > 0, precedes(place, 0) { exchange(place, 0) }
        lower(from: place)
        return element
    }

    @inlinable
    public mutating func removeAll<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable,
        Failure: Swift::Error
    >(
        where shouldBeRemoved: (borrowing E) throws(Failure) -> Bool
    ) throws(Failure)
    where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        let n = Int(clamping: count)
        var kept = 0
        do throws(Failure) {
            var k = 0
            while k < n {
                if try !shouldBeRemoved(column[slot(k)]) {
                    if kept < k { exchange(kept, k) }
                    kept &+= 1
                }
                k &+= 1
            }
        } catch {
            order()
            throw error
        }
        if kept == n { return }
        var end = n
        while end > kept {
            end &-= 1
            _ = column.move(at: slot(end))
        }
        order()
    }

    @inlinable
    package mutating func raise<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        from k: Int
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        var span = column.mutableSpan()
        span.withUnsafeMutableBufferPointer { elements in
            unsafe Self.raise(elements, from: k)
        }
    }

    @inlinable
    package mutating func lower<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        from k: Int
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        var span = column.mutableSpan()
        span.withUnsafeMutableBufferPointer { elements in
            unsafe Self.lower(elements, from: k)
        }
    }

    @inlinable
    package mutating func order<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >() where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        var span = column.mutableSpan()
        span.withUnsafeMutableBufferPointer { elements in
            unsafe Self.order(elements)
        }
    }

    @inlinable
    package mutating func order<
        E: ~Copyable & Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        after old: Int
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        let n = Int(clamping: count)
        let depth = UInt.bitWidth &- n.leadingZeroBitCount
        let (climbs, isPastEnd) = (n &- old).multipliedReportingOverflow(by: depth)
        if !isPastEnd, climbs / 2 < n {
            var k = old
            while k < n {
                raise(from: k)
                k &+= 1
            }
        } else {
            order()
        }
    }
}

extension __HeapDoubleEnded where S: ~Copyable {

    @inlinable
    package static func isMinLevel(_ k: Int) -> Bool {
        !(k &+ 1).leadingZeroBitCount.isMultiple(of: 2)
    }

    @inlinable
    package static func raise<E: ~Copyable & Swift::Comparable>(
        _ elements: UnsafeMutableBufferPointer<E>,
        from k: Int
    ) {
        guard k > 0 else { return }
        let parent = (k - 1) / 2
        var isMin = isMinLevel(k)
        var hole = k
        let value = unsafe take(from: k, in: elements)
        if unsafe precedes(parent, value, in: elements, isMin: isMin) {
            unsafe shift(from: parent, to: hole, in: elements)
            hole = parent
            isMin = !isMin
        }
        while hole > 2 {
            let grandparent = (hole - 3) / 4
            guard unsafe precedes(value, grandparent, in: elements, isMin: isMin) else { break }
            unsafe shift(from: grandparent, to: hole, in: elements)
            hole = grandparent
        }
        unsafe fill(hole, with: value, in: elements)
    }

    @inlinable
    package static func lower<E: ~Copyable & Swift::Comparable>(
        _ elements: UnsafeMutableBufferPointer<E>,
        from k: Int
    ) {
        guard k < elements.count / 2 else { return }
        if isMinLevel(k) {
            unsafe lower(elements, from: k, isMin: true)
        } else {
            unsafe lower(elements, from: k, isMin: false)
        }
    }

    @inlinable
    package static func order<E: ~Copyable & Swift::Comparable>(
        _ elements: UnsafeMutableBufferPointer<E>
    ) {
        var end = elements.count / 2
        guard end > 0 else { return }
        var level = Int.bitWidth - 1 - end.leadingZeroBitCount
        while level >= 0 {
            let start = (1 &<< level) &- 1
            if level.isMultiple(of: 2) {
                var k = end
                while k > start {
                    k &-= 1
                    unsafe lower(elements, from: k, isMin: true)
                }
            } else {
                var k = end
                while k > start {
                    k &-= 1
                    unsafe lower(elements, from: k, isMin: false)
                }
            }
            end = start
            level -= 1
        }
    }

    @inlinable
    @inline(__always)
    package static func precedes<E: ~Copyable & Swift::Comparable>(
        _ a: borrowing E,
        _ b: borrowing E,
        isMin: Bool
    ) -> Bool {
        isMin ? a < b : b < a
    }

    @inlinable
    @inline(__always)
    package static func precedes<E: ~Copyable & Swift::Comparable>(
        _ i: Int,
        _ j: Int,
        in elements: UnsafeMutableBufferPointer<E>,
        isMin: Bool
    ) -> Bool {
        unsafe precedes(elements[i], elements[j], isMin: isMin)
    }

    @inlinable
    @inline(__always)
    package static func precedes<E: ~Copyable & Swift::Comparable>(
        _ i: Int,
        _ value: borrowing E,
        in elements: UnsafeMutableBufferPointer<E>,
        isMin: Bool
    ) -> Bool {
        unsafe precedes(elements[i], value, isMin: isMin)
    }

    @inlinable
    @inline(__always)
    package static func precedes<E: ~Copyable & Swift::Comparable>(
        _ value: borrowing E,
        _ i: Int,
        in elements: UnsafeMutableBufferPointer<E>,
        isMin: Bool
    ) -> Bool {
        unsafe precedes(value, elements[i], isMin: isMin)
    }

    @inlinable
    @inline(__always)
    package static func take<E: ~Copyable>(from i: Int, in elements: UnsafeMutableBufferPointer<E>) -> E {
        unsafe elements.moveElement(from: i)
    }

    @inlinable
    @inline(__always)
    package static func fill<E: ~Copyable>(
        _ hole: Int,
        with value: consuming E,
        in elements: UnsafeMutableBufferPointer<E>
    ) {
        unsafe elements.initializeElement(at: hole, to: value)
    }

    @inlinable
    @inline(__always)
    package static func shift<E: ~Copyable>(
        from i: Int,
        to hole: Int,
        in elements: UnsafeMutableBufferPointer<E>
    ) {
        unsafe fill(hole, with: take(from: i, in: elements), in: elements)
    }

    @inlinable
    @inline(__always)
    package static func settle<E: ~Copyable & Swift::Comparable>(
        _ value: inout E,
        below parent: Int,
        in elements: UnsafeMutableBufferPointer<E>,
        isMin: Bool
    ) {
        if unsafe precedes(parent, value, in: elements, isMin: isMin) {
            unsafe swap(&elements[parent], &value)
        }
    }

    @inlinable
    @inline(__always)
    package static func lower<E: ~Copyable & Swift::Comparable>(
        _ elements: UnsafeMutableBufferPointer<E>,
        from k: Int,
        isMin: Bool
    ) {
        let n = elements.count
        var hole = k
        var value = unsafe take(from: k, in: elements)
        var grandchild = 4 &* hole &+ 3

        while grandchild < n &- 3 {
            var first = grandchild
            if unsafe precedes(grandchild &+ 1, first, in: elements, isMin: isMin) { first = grandchild &+ 1 }
            var second = grandchild &+ 2
            if unsafe precedes(grandchild &+ 3, second, in: elements, isMin: isMin) { second = grandchild &+ 3 }
            if unsafe precedes(second, first, in: elements, isMin: isMin) { first = second }
            guard unsafe precedes(first, value, in: elements, isMin: isMin) else {
                unsafe fill(hole, with: value, in: elements)
                return
            }
            unsafe shift(from: first, to: hole, in: elements)
            hole = first
            grandchild = 4 &* hole &+ 3
            unsafe settle(&value, below: (hole &- 1) &>> 1, in: elements, isMin: isMin)
        }

        let child = 2 &* hole &+ 1
        if child < n {
            var first = child
            if child &+ 1 < n, unsafe precedes(child &+ 1, first, in: elements, isMin: isMin) { first = child &+ 1 }
            var next = grandchild
            while next < n {
                if unsafe precedes(next, first, in: elements, isMin: isMin) { first = next }
                next &+= 1
            }
            if unsafe precedes(first, value, in: elements, isMin: isMin) {
                unsafe shift(from: first, to: hole, in: elements)
                hole = first
                if first >= grandchild {
                    unsafe settle(&value, below: (first &- 1) &>> 1, in: elements, isMin: isMin)
                }
            }
        }
        unsafe fill(hole, with: value, in: elements)
    }
}

extension __HeapDoubleEnded where S: ~Copyable {

    @inlinable
    public init<E: ~Copyable, Resource: Memory.Growable & ~Copyable>(
        minimumCapacity: Storage<Memory.Allocator<Resource>>.Contiguous<E>.Capacity = .init(clamping: Index<E>.Count(4))
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        self.init(ordered: S(minimumCapacity: minimumCapacity))
    }

    @inlinable
    public init<E: Swift::Comparable, Resource: Memory.Growable & ~Copyable>(
        _ elements: some Swift::Sequence<E>
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        self.init(minimumCapacity: .init(clamping: Index<E>.Count(UInt(clamping: elements.underestimatedCount))))
        push(contentsOf: elements)
    }

    @inlinable
    public func clone<E, Resource: Memory.Growable & ~Copyable>() -> Self
    where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        Self(ordered: column.clone())
    }

    @inlinable
    public mutating func reserve<E: ~Copyable, Resource: Memory.Growable & ~Copyable>(
        minimum: Storage<Memory.Allocator<Resource>>.Contiguous<E>.Capacity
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
        raise(from: Int(clamping: count) &- 1)
    }

    @inlinable
    public mutating func push<
        E: Swift::Comparable,
        Resource: Memory.Growable & ~Copyable
    >(
        contentsOf elements: some Swift::Sequence<E>
    ) where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        let old = Int(clamping: count)
        column.append(contentsOf: elements)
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
