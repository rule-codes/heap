#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import Heap
    import Tagged
    import Testing

    extension Allocations {
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let capacity = Tagged<Swift.Int, Cardinal>(_unchecked: Cardinal(Swift.UInt(8)))
        // WHY: set once and never mutated; the optimizer cannot fold the counted call.
        nonisolated(unsafe) static let element: Swift.Int = 7

        static func filled() -> Heap::Heap<Swift.Int> {
            var heap = Heap::Heap<Swift.Int>(minimumCapacity: Self.capacity)
            heap.push(3)
            heap.push(1)
            heap.push(2)
            return heap
        }

        @Test
        func `__Heap.init(minimumCapacity:) by hand`() {
            Self.record("__Heap.init(minimumCapacity:)", expected: 1) {
                Benchmark.consume(Heap::Heap<Swift.Int>(minimumCapacity: Self.capacity))
            }
        }

        @Test
        func `__Heap.push(_:) by hand`() {
            var heap = Heap::Heap<Swift.Int>(minimumCapacity: Self.capacity)
            Self.record("__Heap.push(_:)", expected: 0) {
                heap.push(Self.element)
            }
            Benchmark.consume(heap.count)
        }

        @Test
        func `__Heap.pop() by hand`() {
            var heap = Self.filled()
            Self.record("__Heap.pop()", expected: 0) {
                Benchmark.consume(heap.pop())
            }
        }

        @Test
        func `__Heap.count by hand`() {
            let heap = Self.filled()
            Self.record("__Heap.count", expected: 0) {
                Benchmark.consume(heap.count)
            }
        }

        @Test
        func `__Heap.isEmpty by hand`() {
            let heap = Self.filled()
            Self.record("__Heap.isEmpty", expected: 0) {
                Benchmark.consume(heap.isEmpty)
            }
        }

        @Test
        func `__Heap.min by hand`() {
            let heap = Self.filled()
            Self.record("__Heap.min", expected: 0) {
                Benchmark.consume(heap.min)
            }
        }

        @Test
        func `__Heap.forEach(_:) by hand`() {
            let heap = Self.filled()
            var sum = 0
            Self.record("__Heap.forEach(_:)", expected: 0) {
                heap.forEach { sum &+= $0 }
            }
            Benchmark.consume(sum)
        }

        @Test
        func `__Heap.take() by hand`() {
            var first: Heap::Heap<Swift.Int>? = Self.filled()
            var second: Heap::Heap<Swift.Int>? = Self.filled()
            Self.record("__Heap.take()", expected: 0) {
                if let heap = first.take() {
                    Benchmark.consume(heap.take())
                } else if let heap = second.take() {
                    Benchmark.consume(heap.take())
                }
            }
        }
    }
#endif
