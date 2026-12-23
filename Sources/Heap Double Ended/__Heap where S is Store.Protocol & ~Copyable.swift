public import Buffer
public import Buffer_Linear
public import Heap
public import Memory
public import Storage
public import Store

extension __Heap where S: Store.`Protocol` & ~Copyable {

    public typealias DoubleEnded =
        __HeapDoubleEnded<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<S.Element>>.Linear>
}
