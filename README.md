# heap

Use this package when elements, including ~Copyable ones, must leave smallest first, whatever order they arrived in: a priority queue ordered by the element's own <.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/heap", branch: "main")`
- `.product(name: "Heap", package: "heap")`
- `.product(name: "Heap Bucket", package: "heap")`
- `.product(name: "Heap Double Ended", package: "heap")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Heap` (library)
- `Heap Bucket` (library)
- `Heap Double Ended` (library)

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

### Heap_Bucket

- `__Heap.Bucket` (typealias)
- `__HeapBucket` (struct)
- `__HeapBucket.Ring` (typealias)

### Heap_Double_Ended

- `__Heap.DoubleEnded` (typealias)
- `__HeapDoubleEnded` (struct)
