import Byte
import Fuzz_Support
import IETF_RFC_9112

/// Reads requests from a connection, whole and in pieces. The first byte chooses the size of a piece. Both ways
/// give the same events and refuse the same bytes, and no header holds CR, LF or NUL.
@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    // SAFETY: libFuzzer gives `size` bytes at `data`, alive for this call.
    var bytes = unsafe [Byte](bitPatterns: UnsafeBufferPointer(start: data, count: size))
    guard !bytes.isEmpty else { return 0 }
    let piece = Int(bytes.removeFirst().bitPattern) % 64 + 1

    let whole = Read(bytes, piece: max(bytes.count, 1))
    let pieces = Read(bytes, piece: piece)
    precondition(whole.events == pieces.events, "pieces give other events than the whole")
    precondition(whole.refused == pieces.refused, "pieces are refused where the whole is not, or the other way")

    for case .head(let head) in whole.events {
        for field in head.headers {
            var line: [Byte] = []
            field.value.serialize(into: &line)
            precondition(!line.contains { [0x0D, 0x0A, 0x00].contains($0.bitPattern) }, "a header holds CR, LF or NUL")
        }
    }
    return 0
}
