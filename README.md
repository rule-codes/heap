# heap

Use this package when elements, including ~Copyable ones, must leave smallest first, whatever order they arrived in: a priority queue ordered by the element's own <.

Class: atom.

## Products

- `Heap` (library)
- `Heap Bucket` (library)

## Traits

- `Bitset`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Heap

- `Heap` (typealias)
- `__Heap` (struct)

## Laws

- Min-first: each `pop()` returns an element no greater than any element still in the heap. Draining a heap yields its elements in ascending order, duplicates included.
- Equal elements leave in no specified order: the heap is not stable, so insertion order does not break ties.
- `min` reads the root without removing it. It is not optional, so it requires a non-empty heap: check `isEmpty` first. `push` and `pop` take O(log n) comparisons; `min`, `count` and `isEmpty` take O(1).
- `forEach` visits every element once, in the heap's layout order, not in sorted order, and changes nothing. It takes O(n).
- `pop()` returns `nil` exactly when the heap is empty, and leaves the heap unchanged.
- Growth past `minimumCapacity` reallocates and keeps the min-first order.
- `take()` hands back the column in implicit binary-heap layout, not in sorted order: the children of slot `k` sit at `2k + 1` and `2k + 2` and neither is smaller than slot `k`.
- `Heap<E>.Bucket`, in the target `Heap Bucket` behind the trait `Bitset`, is a bucket queue over a small bounded key: `pop()` gives the oldest element of the largest non-empty key, so equal keys leave in arrival order. `pop(key:)` gives the oldest element of one key. Both return `nil` when no element waits.
- The number of keys is fixed when the bucket queue is made; a key at or above it stops the program. `push`, `pop(key:)`, `count` and `isEmpty` take O(1); `pop()` takes O(keys / 64) to find the largest non-empty key, and no allocation once the ring of its key has grown.
