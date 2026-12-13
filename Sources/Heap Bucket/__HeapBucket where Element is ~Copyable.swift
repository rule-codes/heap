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
            let width = Int(bitPattern: keys)
            precondition(width > 0, "a bucket queue needs at least one key")
            var rings = Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Ring?>>.Linear(
                minimumCapacity: Index<Ring?>.Count(keys)
            )
            for _ in 0..<width { rings.append(nil) }
            let occupied: Bitset
            do {
                occupied = try Bitset(capacity: keys)
            } catch {
                preconditionFailure("a bitset of \(width) keys")
            }
            self.init(rings: rings, occupied: occupied, keys: width)
        }

        @inlinable
        public var count: Index<Element>.Count { Index<Element>.Count(UInt(total)) }

        @inlinable
        public var isEmpty: Bool { total == 0 }

        @inlinable
        package func slot(_ key: Ordinal) -> Index<Ring?> {
            precondition(Int(bitPattern: key) < keys, "key out of range")
            return Index(key)
        }

        @inlinable
        public mutating func push(_ element: consuming Element, key: Ordinal) {
            let slot = slot(key)
            var ring: Ring =
                if let existing = rings[slot].take() {
                    existing
                } else {
                    Ring(minimumCapacity: Index<Element>.Count(UInt(4)))
                }
            ring.push(element, to: .back)
            rings[slot] = consume ring
            mark(key, occupied: true)
            total += 1
        }

        @inlinable
        public mutating func pop() -> Element? {
            guard let top = occupied.max else { return nil }
            return pop(key: top)
        }

        @inlinable
        public mutating func pop(key: Ordinal) -> Element? {
            let slot = slot(key)
            guard var ring = rings[slot].take() else { return nil }
            if ring.isEmpty {
                rings[slot] = consume ring
                return nil
            }
            let element = ring.pop(from: .front)
            if ring.isEmpty { mark(key, occupied: false) }
            rings[slot] = consume ring
            total -= 1
            return element
        }

        @inlinable
        package mutating func mark(_ key: Ordinal, occupied isOccupied: Bool) {
            do {
                if isOccupied {
                    _ = try occupied.insert(key)
                } else {
                    _ = try occupied.remove(key)
                }
            } catch {
                preconditionFailure("key \(Int(bitPattern: key)) lies inside the bitset")
            }
        }
    }
#endif
