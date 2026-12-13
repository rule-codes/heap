#if Bitset
    public import Bitset
    public import Buffer
    public import Buffer_Linear
    public import Buffer_Ring
    public import Memory
    public import Storage

    @_documentation(visibility: public)
    @frozen
    public struct __HeapBucket<Element: ~Copyable>: ~Copyable {

        @usableFromInline
        package var rings: Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Ring?>>.Linear

        @usableFromInline
        package var occupied: Bitset

        @usableFromInline
        package var total: Int

        @usableFromInline
        package let keys: Int

        @inlinable
        package init(
            rings: consuming Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Ring?>>.Linear,
            occupied: Bitset,
            keys: Int
        ) {
            self.rings = rings
            self.occupied = occupied
            self.total = 0
            self.keys = keys
        }
    }

    extension __HeapBucket where Element: ~Copyable {

        public typealias Ring = Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring
    }

    extension __HeapBucket: Sendable where Element: Sendable & ~Copyable {}
#endif
