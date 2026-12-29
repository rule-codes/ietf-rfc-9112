import Byte
import Fuzz_Support
import IETF_RFC_9112

/// Reads a chunked body with both readers, the connection's decoder (whole and in pieces) and the chunked coder. The
/// first byte chooses the size of a piece. A body the decoder reads is read by the coder with the same bytes.
@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    // SAFETY: libFuzzer gives `size` bytes at `data`, alive for this call.
    var body = unsafe [Byte](bitPatterns: UnsafeBufferPointer(start: data, count: size))
    guard !body.isEmpty else { return 0 }
    let piece = Int(body.removeFirst().bitPattern) % 64 + 1

    let head = "POST / HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n".utf8.map(Byte.init(bitPattern:))
    let whole = Read(head + body, piece: head.count + body.count)
    let pieces = Read(head + body, piece: piece)
    precondition(whole.events == pieces.events, "pieces give other events than the whole")
    precondition(whole.refused == pieces.refused, "pieces are refused where the whole is not, or the other way")

    var rest = body[...]
    let result: IETF.RFC.`9112`.Transfer.Coding.Chunked.Result?
    do throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
        result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&rest)
    } catch {
        result = nil
    }

    var read: [Byte] = []
    var ended = false
    for event in whole.events.prefix(3) {
        switch event {
        case .body(let bytes): read = bytes
        case .end: ended = true
        case .head: break
        }
    }
    if ended {
        precondition(result?.data == read, "the coder reads other bytes than the decoder")
    }
    return 0
}
