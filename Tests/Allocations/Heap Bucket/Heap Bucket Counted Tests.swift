#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import Heap
    import Heap_Bucket
    import Ordinal
    import Testing

    extension Allocations {
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let keys = Cardinal(Swift.UInt(4))
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let key = Ordinal(Swift.UInt(2))
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let element: Swift.Int = 7

        static func grown() -> Heap::Heap<Swift.Int>.Bucket {
            var bucket = Heap::Heap<Swift.Int>.Bucket(keys: Self.keys)
            for value in 0..<16 { bucket.push(value, key: Self.key) }
            while bucket.pop() != nil {}
            return bucket
        }

        static func filled() -> Heap::Heap<Swift.Int>.Bucket {
            var bucket = Self.grown()
            for value in 0..<8 { bucket.push(value, key: Self.key) }
            return bucket
        }

        @Test
        func `__HeapBucket.init(keys:) by hand`() {
            Self.record("__HeapBucket.init(keys:)", expected: 2) {
                Benchmark.consume(Heap::Heap<Swift.Int>.Bucket(keys: Self.keys))
            }
        }

        @Test
        func `__HeapBucket.push(_:key:) by hand`() {
            var bucket = Self.grown()
            Self.record("__HeapBucket.push(_:key:)", expected: 0) {
                bucket.push(Self.element, key: Self.key)
            }
            Benchmark.consume(bucket.count)
        }

        @Test
        func `__HeapBucket.pop() by hand`() {
            var bucket = Self.filled()
            Self.record("__HeapBucket.pop()", expected: 0) {
                Benchmark.consume(bucket.pop())
            }
        }

        @Test
        func `__HeapBucket.pop(key:) by hand`() {
            var bucket = Self.filled()
            Self.record("__HeapBucket.pop(key:)", expected: 0) {
                Benchmark.consume(bucket.pop(key: Self.key))
            }
        }

        @Test
        func `__HeapBucket.count by hand`() {
            let bucket = Self.filled()
            Self.record("__HeapBucket.count", expected: 0) {
                Benchmark.consume(bucket.count)
            }
        }

        @Test
        func `__HeapBucket.isEmpty by hand`() {
            let bucket = Self.filled()
            Self.record("__HeapBucket.isEmpty", expected: 0) {
                Benchmark.consume(bucket.isEmpty)
            }
        }
    }
#endif
