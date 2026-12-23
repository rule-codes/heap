public import Buffer
public import Index
public import Store

extension __StoreProtocol where Self: Buffer.`Protocol` & ~Copyable {

    @inlinable
    package func visit(_ body: (borrowing Element) -> Void) {
        var slot: Index<Element> = .zero
        let end = count.map(Ordinal.init)
        while slot < end {
            body(self[slot])
            slot = slot.successor.saturating()
        }
    }
}
