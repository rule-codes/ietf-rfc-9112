public import Byte
public import IETF_RFC_9112
import IETF_RFC_9110
import Stream

/// What the server decoder reads from bytes that arrive in pieces.
public struct Read {

    /// The events, with the pieces of one body joined.
    public var events: [IETF.RFC.`9112`.Connection.Server.Decoder.Event] = []

    /// Whether the decoder refused the bytes.
    public var refused = false

    /// Presents `bytes` to a new decoder, `piece` more each time, as `Stream.Messages` does.
    public init(_ bytes: [Byte], piece: Int, limits: IETF.RFC.`9112`.Message.Limits = .default) {
        var decoder = IETF.RFC.`9112`.Connection.Server.Decoder(limits: limits)
        var start = 0
        var available = 0
        var again = false
        do throws(IETF.RFC.`9112`.Connection.Server.Decoder.Error) {
            while true {
                while start < available || again {
                    again = false
                    let step = try decoder.decode(bytes.span.extracting(start..<available))
                    var consumed = 0
                    switch consume step {
                    case .message(let event, let count):
                        consumed = count
                        again = true
                        add(event)

                    case .more(let count), .skipped(let count):
                        consumed = count
                    }
                    precondition(consumed >= 0 && consumed <= available - start, "the decoder consumed bytes it was not given")
                    start += consumed
                    if consumed == 0 && !again { break }
                }
                guard available < bytes.count else { break }
                available = min(bytes.count, available + piece)
            }
            if let event = try decoder.end(bytes.span.extracting(start..<available)) { add(event) }
        } catch {
            refused = true
        }
    }

    private mutating func add(_ event: IETF.RFC.`9112`.Connection.Server.Decoder.Event) {
        if case .body(let more) = event, case .body(let some)? = events.last {
            events[events.count - 1] = .body(some + more)
        } else {
            events.append(event)
        }
    }
}

/// The bytes libFuzzer gives a target.
public func input(_ data: UnsafePointer<UInt8>?, _ size: Int) -> [Byte] {
    var bytes: [Byte] = []
    bytes.reserveCapacity(size)
    for index in 0..<size {
        // SAFETY: libFuzzer gives `size` bytes at `data`, alive for this call.
        if let byte = unsafe data?[index] { bytes.append(Byte(bitPattern: byte)) }
    }
    return bytes
}
