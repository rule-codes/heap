#if Bitset
    public import Bitset
    public import Buffer
    public import Buffer_Linear
    public import Buffer_Ring
    public import Cardinal
    public import Index
    public import Memory
    public import Ordinal
    public import Storage

    extension __HeapBucket where Element: ~Copyable {

        @inlinable
        public init(keys: Cardinal) {
            let occupied: Bitset
            do {
                occupied = try Bitset(capacity: keys)
            } catch {
                occupied = Bitset()
            }
            let width = Index<Ring?>.Count(UInt(clamping: occupied.capacity))
            var rings = Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Ring?>>.Linear(
                minimumCapacity: .init(clamping: width)
            )
            while rings.count < width { rings.append(nil) }
            self.init(rings: rings, occupied: occupied)
        }

        @inlinable
        public var count: Index<Element>.Count { total }

        @inlinable
        public var isEmpty: Bool { total == .zero }

        @inlinable
        package func slot(_ key: Ordinal) throws(Bitset.Error) -> Index<Ring?> {
            let slot = Index<Ring?>(key)
            guard slot < rings.count.map(Ordinal.init) else {
                throw .bounds(.init(member: key, capacity: rings.count.cardinal))
            }
            return slot
        }

        @inlinable
        public mutating func push(_ element: consuming Element, key: Ordinal) -> Element? {
            let slot: Index<Ring?>
            do {
                slot = try self.slot(key)
                _ = try occupied.insert(key)
            } catch {
                return element
            }
            var ring: Ring =
                if let existing = rings[slot].take() {
                    existing
                } else {
                    Ring(minimumCapacity: .init(clamping: Index<Element>.Count(UInt(4))))
                }
            ring.push(element, to: .back)
            rings[slot] = consume ring
            total = total.add.saturating(.one)
            return nil
        }

        @inlinable
        public mutating func pop() -> Element? {
            guard let top = occupied.max else { return nil }
            return pop(key: top)
        }

        @inlinable
        public mutating func pop(key: Ordinal) -> Element? {
            do {
                let slot = try slot(key)
                guard var ring = rings[slot].take() else { return nil }
                let element = ring.pop(from: .front)
                if ring.isEmpty { _ = try occupied.remove(key) }
                rings[slot] = consume ring
                guard let element else { return nil }
                total = total.subtract.saturating(.one)
                return element
            } catch {
                return nil
            }
        }
    }
#endif
