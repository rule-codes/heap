#if Bitset
    public import Heap
    public import Store

    extension __Heap where S: Store.`Protocol` & ~Copyable {

        public typealias Bucket = __HeapBucket<S.Element>
    }
#endif
