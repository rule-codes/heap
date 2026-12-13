#if Bitset
    import Cardinal
    import Index
    import Ordinal
    import Testing

    @testable import Heap_Bucket

    private struct SplitMix64: RandomNumberGenerator {
        var state: UInt64
        init(seed: UInt64) { self.state = seed }
    }

    extension SplitMix64 {
        mutating func next() -> UInt64 {
            state = state &+ 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
    }

    private struct Model {
        var rings: [[Int]]
        init(keys: Int) { rings = Array(repeating: [], count: keys) }

        mutating func push(_ value: Int, key: Int) { rings[key].append(value) }

        mutating func pop(key: Int) -> Int? {
            rings[key].isEmpty ? nil : rings[key].removeFirst()
        }

        mutating func pop() -> Int? {
            guard let key = rings.indices.last(where: { !rings[$0].isEmpty }) else { return nil }
            return pop(key: key)
        }

        var count: Int { rings.reduce(0) { $0 + $1.count } }
    }

    private struct Job: ~Copyable {
        let id: Int
    }

    @Suite
    struct `Heap.Bucket Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }

    extension `Heap.Bucket Tests`.Unit {
        @Test
        func `pop gives the largest key first and arrival order within a key`() {
            var bucket = Heap<Int>.Bucket(keys: 4)
            bucket.push(10, key: 1)
            bucket.push(30, key: 3)
            bucket.push(11, key: 1)
            bucket.push(31, key: 3)
            bucket.push(0, key: 0)
            var order: [Int] = []
            while let next = bucket.pop() { order.append(next) }
            #expect(order == [30, 31, 10, 11, 0])
        }

        @Test
        func `pop(key:) takes the oldest of one key on purpose`() {
            var bucket = Heap<Int>.Bucket(keys: 4)
            bucket.push(30, key: 3)
            bucket.push(10, key: 1)
            bucket.push(11, key: 1)
            #expect(bucket.pop(key: 1) == 10)
            #expect(bucket.pop() == 30)
            #expect(bucket.pop() == 11)
            #expect(bucket.pop() == nil)
        }

        @Test
        func `count and isEmpty follow push and pop`() {
            var bucket = Heap<Int>.Bucket(keys: 2)
            let emptyAtStart = bucket.isEmpty
            let countAtStart = bucket.count
            bucket.push(1, key: 0)
            bucket.push(2, key: 1)
            let emptyAfterPush = bucket.isEmpty
            let countAfterPush = bucket.count
            _ = bucket.pop()
            let countAfterPop = bucket.count
            #expect(emptyAtStart)
            #expect(countAtStart == Index<Int>.Count(0))
            #expect(!emptyAfterPush)
            #expect(countAfterPush == Index<Int>.Count(2))
            #expect(countAfterPop == Index<Int>.Count(1))
        }

        @Test
        func `~Copyable elements move through the queue`() {
            var bucket = Heap<Job>.Bucket(keys: 3)
            bucket.push(Job(id: 1), key: 0)
            bucket.push(Job(id: 2), key: 2)
            bucket.push(Job(id: 3), key: 2)
            var ids: [Int] = []
            while let job = bucket.pop() { ids.append(job.id) }
            #expect(ids == [2, 3, 1])
        }
    }

    extension `Heap.Bucket Tests`.`Edge Case` {
        @Test
        func `pop on an empty queue and an unused key gives nil`() {
            var bucket = Heap<Int>.Bucket(keys: 3)
            #expect(bucket.pop() == nil)
            #expect(bucket.pop(key: 1) == nil)
            bucket.push(5, key: 1)
            #expect(bucket.pop(key: 2) == nil)
            #expect(bucket.pop(key: 1) == 5)
            #expect(bucket.pop(key: 1) == nil)
            let empty = bucket.isEmpty
            #expect(empty)
        }

        @Test
        func `one key behaves as a first in, first out queue across growth`() {
            var bucket = Heap<Int>.Bucket(keys: 1)
            for value in 0..<100 { bucket.push(value, key: 0) }
            var order: [Int] = []
            while let next = bucket.pop() { order.append(next) }
            #expect(order == Array(0..<100))
        }

        @Test
        func `keys beyond one machine word keep their order`() {
            var bucket = Heap<Int>.Bucket(keys: 130)
            bucket.push(1, key: 0)
            bucket.push(2, key: 129)
            bucket.push(3, key: 64)
            bucket.push(4, key: 63)
            var order: [Int] = []
            while let next = bucket.pop() { order.append(next) }
            #expect(order == [2, 3, 4, 1])
        }
    }

    extension `Heap.Bucket Tests`.Integration {
        @Test(arguments: [1, 5, 64, 70])
        func `2000 mixed operations agree with the model`(keys: Int) {
            var rng = SplitMix64(seed: 0x5EED_B0C4_E700_0000 &+ UInt64(keys))
            var bucket = Heap<Int>.Bucket(keys: Cardinal(UInt(keys)))
            var model = Model(keys: keys)
            var serial = 0
            var mismatches = 0

            for _ in 0..<2000 {
                let roll = Int(rng.next() % 100)
                if roll < 55 {
                    let key = Int(rng.next() % UInt64(keys))
                    bucket.push(serial, key: Ordinal(UInt(key)))
                    model.push(serial, key: key)
                    serial += 1
                } else if roll < 85 {
                    if bucket.pop() != model.pop() { mismatches += 1 }
                } else {
                    let key = Int(rng.next() % UInt64(keys))
                    if bucket.pop(key: Ordinal(UInt(key))) != model.pop(key: key) { mismatches += 1 }
                }
                if bucket.count != Index<Int>.Count(UInt(model.count)) { mismatches += 1 }
            }
            while let expected = model.pop() {
                if bucket.pop() != expected { mismatches += 1 }
            }
            #expect(mismatches == 0)
            #expect(bucket.pop() == nil)
            let empty = bucket.isEmpty
            #expect(empty)
        }
    }
#endif
