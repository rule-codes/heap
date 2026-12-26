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
    public var max: S.Element {
        _read {
            precondition(!column.isEmpty)
            yield column[slot(place(of: .back))]
        }
    }

    @inlinable
    package func slot(_ k: Int) -> Index<S.Element> {
        Index(Ordinal(UInt(k)))
    }

    @inlinable
    package func place(of position: Buffer.Position) -> Int {
        let n = Int(clamping: count)
        return switch position {
        case .front: 0
        case .back where n < 3: Swift.max(n - 1, 0)
        case .back: column[slot(1)] < column[slot(2)] ? 2 : 1
        }
    }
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
    public mutating func pop<E: ~Copyable & Swift::Comparable, Resource: Memory.Growable & ~Copyable>(
        from position: Buffer.Position
    ) -> E? where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        let n = Int(clamping: count)
        if n == 0 { return nil }
        let place = place(of: position)
        if place < n - 1 { column.swapAt(slot(place), slot(n - 1)) }
        let element = column.move(at: slot(n - 1))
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
    ) -> E where S == Buffer<Storage<Memory.Allocator<Resource>>.Contiguous<E>>.Linear {
        precondition(!column.isEmpty)
        let place = place(of: position)
        swap(&column[slot(place)], &element)
        if place > 0, column[slot(place)] < column[slot(0)] {
            column.swapAt(slot(place), slot(0))
        }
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
    package static func isMinLevel(_ k: Int) -> Bool {
        !(k + 1).leadingZeroBitCount.isMultiple(of: 2)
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
        let value = unsafe elements.moveElement(from: k)
        if isMin ? unsafe elements[parent] < value : unsafe value < elements[parent] {
            unsafe elements.initializeElement(at: hole, to: elements.moveElement(from: parent))
            hole = parent
            isMin.toggle()
        }
        while hole > 2 {
            let grandparent = (hole - 3) / 4
            guard isMin ? unsafe value < elements[grandparent] : unsafe elements[grandparent] < value
            else { break }
            unsafe elements.initializeElement(at: hole, to: elements.moveElement(from: grandparent))
            hole = grandparent
        }
        unsafe elements.initializeElement(at: hole, to: value)
    }

    @inlinable
    package static func lower<E: ~Copyable & Swift::Comparable>(
        _ elements: UnsafeMutableBufferPointer<E>,
        from k: Int
    ) {
        guard 2 * k + 1 < elements.count else { return }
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
            let start = (1 &<< level) - 1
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
    package static func lower<E: ~Copyable & Swift::Comparable>(
        _ elements: UnsafeMutableBufferPointer<E>,
        from k: Int,
        isMin: Bool
    ) {
        let n = elements.count
        var hole = k
        var value = unsafe elements.moveElement(from: k)
        var grandchild = 4 &* hole &+ 3

        while grandchild < n &- 3 {
            var first = grandchild
            if unsafe precedes(elements[grandchild &+ 1], elements[first], isMin: isMin) {
                first = grandchild &+ 1
            }
            var second = grandchild &+ 2
            if unsafe precedes(elements[grandchild &+ 3], elements[second], isMin: isMin) {
                second = grandchild &+ 3
            }
            if unsafe precedes(elements[second], elements[first], isMin: isMin) { first = second }
            guard unsafe precedes(elements[first], value, isMin: isMin) else {
                unsafe elements.initializeElement(at: hole, to: value)
                return
            }
            unsafe elements.initializeElement(at: hole, to: elements.moveElement(from: first))
            hole = first
            grandchild = 4 &* hole &+ 3
            let parent = (hole &- 1) &>> 1
            if unsafe precedes(elements[parent], value, isMin: isMin) {
                unsafe swap(&elements[parent], &value)
            }
        }

        let child = 2 &* hole &+ 1
        if child < n {
            var first = child
            if child &+ 1 < n, unsafe precedes(elements[child &+ 1], elements[first], isMin: isMin) {
                first = child &+ 1
            }
            var next = grandchild
            while next < n {
                if unsafe precedes(elements[next], elements[first], isMin: isMin) { first = next }
                next &+= 1
            }
            if unsafe precedes(elements[first], value, isMin: isMin) {
                unsafe elements.initializeElement(at: hole, to: elements.moveElement(from: first))
                hole = first
                if first >= grandchild {
                    let parent = (first &- 1) &>> 1
                    if unsafe precedes(elements[parent], value, isMin: isMin) {
                        unsafe swap(&elements[parent], &value)
                    }
                }
            }
        }
        unsafe elements.initializeElement(at: hole, to: value)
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
