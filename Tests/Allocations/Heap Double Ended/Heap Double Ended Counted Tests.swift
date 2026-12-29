#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Buffer
    import Buffer_Linear
    import Cardinal
    import Heap
    import Heap_Double_Ended
    import Memory
    import Storage
    import Tagged
    import Testing

    extension Allocations {
        static let capacity = Tagged<Swift.Int, Cardinal>(_unchecked: Cardinal(Swift.UInt(32)))
        static let element: Swift.Int = 7

        static func column() -> Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Swift.Int>>.Linear {
            var column = Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Swift.Int>>.Linear(
                minimumCapacity: .init(clamping: Self.capacity)
            )
            for value in [3, 1, 2, 5, 4] { column.append(value) }
            return column
        }

        static func filled() -> Heap::Heap<Swift.Int>.DoubleEnded {
            Heap::Heap<Swift.Int>.DoubleEnded(column: Self.column())
        }

        @Test
        func `__HeapDoubleEnded.init(minimumCapacity:) by hand`() {
            Self.record("__HeapDoubleEnded.init(minimumCapacity:)", expected: 1) {
                Benchmark.consume(Heap::Heap<Swift.Int>.DoubleEnded(minimumCapacity: .init(clamping: Self.capacity)))
            }
        }

        @Test
        func `__HeapDoubleEnded.init(column:) by hand`() {
            Self.record("__HeapDoubleEnded.init(column:)", expected: 1) {
                Benchmark.consume(Self.filled())
            }
        }

        @Test
        func `__HeapDoubleEnded.init(_:) by hand`() {
            Self.record("__HeapDoubleEnded.init(_:)", expected: 1) {
                Benchmark.consume(Heap::Heap<Swift.Int>.DoubleEnded(0..<Self.element))
            }
        }

        @Test
        func `__HeapDoubleEnded.clone() by hand`() {
            let heap = Self.filled()
            Self.record("__HeapDoubleEnded.clone()", expected: 1) {
                Benchmark.consume(heap.clone())
            }
        }

        @Test
        func `__HeapDoubleEnded.reserve(minimum:) by hand`() {
            var heap = Self.filled()
            Self.record("__HeapDoubleEnded.reserve(minimum:)", expected: 0) {
                heap.reserve(minimum: .init(clamping: Self.capacity))
            }
            Benchmark.consume(heap.count)
        }

        @Test
        func `__HeapDoubleEnded.push(_:) by hand`() {
            var heap = Self.filled()
            Self.record("__HeapDoubleEnded.push(_:)", expected: 0) {
                heap.push(Self.element)
            }
            Benchmark.consume(heap.count)
        }

        @Test
        func `__HeapDoubleEnded.push(contentsOf:) by hand`() {
            var heap = Self.filled()
            Self.record("__HeapDoubleEnded.push(contentsOf: some Swift::Sequence<E>)", expected: 0) {
                heap.push(contentsOf: 0..<Self.element)
            }
            Benchmark.consume(heap.count)
        }

        @Test
        func `__HeapDoubleEnded.push(contentsOf:) with a column by hand`() {
            var heap = Self.filled()
            Self.record("__HeapDoubleEnded.push(contentsOf: S)", expected: 1) {
                heap.push(contentsOf: Self.column())
            }
            Benchmark.consume(heap.count)
        }

        @Test
        func `__HeapDoubleEnded.pop(from:) by hand`() {
            var heap = Self.filled()
            Self.record("__HeapDoubleEnded.pop(from:)", expected: 0) {
                Benchmark.consume(heap.pop(from: .back))
            }
        }

        @Test
        func `__HeapDoubleEnded.replace(at:with:) by hand`() {
            var heap = Self.filled()
            Self.record("__HeapDoubleEnded.replace(at:with:)", expected: 0) {
                Benchmark.consume(heap.replace(at: .front, with: Self.element))
            }
        }

        @Test
        func `__HeapDoubleEnded.removeAll(where:) by hand`() {
            var heap = Self.filled()
            Self.record("__HeapDoubleEnded.removeAll(where:)", expected: 0) {
                heap.removeAll { $0 < 3 }
            }
            Benchmark.consume(heap.count)
        }

        @Test
        func `__HeapDoubleEnded.count by hand`() {
            let heap = Self.filled()
            Self.record("__HeapDoubleEnded.count", expected: 0) {
                Benchmark.consume(heap.count)
            }
        }

        @Test
        func `__HeapDoubleEnded.isEmpty by hand`() {
            let heap = Self.filled()
            Self.record("__HeapDoubleEnded.isEmpty", expected: 0) {
                Benchmark.consume(heap.isEmpty)
            }
        }

        @Test
        func `__HeapDoubleEnded.min by hand`() {
            let heap = Self.filled()
            Self.record("__HeapDoubleEnded.min", expected: 0) {
                Benchmark.consume(heap.min)
            }
        }

        @Test
        func `__HeapDoubleEnded.max by hand`() {
            let heap = Self.filled()
            Self.record("__HeapDoubleEnded.max", expected: 0) {
                Benchmark.consume(heap.max)
            }
        }

        @Test
        func `__HeapDoubleEnded.peek(at:_:) by hand`() {
            let heap = Self.filled()
            Self.record("__HeapDoubleEnded.peek(at:_:)", expected: 0) {
                Benchmark.consume(heap.peek(at: .back) { $0 })
            }
        }

        @Test
        func `__HeapDoubleEnded.forEach(_:) by hand`() {
            let heap = Self.filled()
            var sum = 0
            Self.record("__HeapDoubleEnded.forEach(_:)", expected: 0) {
                heap.forEach { sum &+= $0 }
            }
            Benchmark.consume(sum)
        }
    }
#endif
