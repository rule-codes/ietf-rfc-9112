import Byte
import Fuzz_Support
import IETF_RFC_9110
import IETF_RFC_9112

/// Reads one field line under each rule for obsolete line folding. A field that was read holds no CR, LF or NUL,
/// and the line written from it reads again.
@c(LLVMFuzzerTestOneInput)
public func fuzz(_ data: UnsafePointer<UInt8>?, _ size: Int) -> CInt {
    // SAFETY: libFuzzer gives `size` bytes at `data`, alive for this call.
    let bytes = unsafe [Byte](bitPatterns: UnsafeBufferPointer(start: data, count: size))

    for policy in [IETF.RFC.`9112`.Field.ObsFold.Policy.rejected, .space, .discard] {
        let coder = IETF.RFC.`9112`.Field.Coder<ArraySlice<Byte>, [Byte]>(policy: policy)
        var rest = bytes[...]
        let field: IETF.RFC.`9110`.Field
        do throws(IETF.RFC.`9112`.Field.Error) {
            field = try coder.parse(&rest)
        } catch {
            continue
        }

        var line: [Byte] = []
        do throws(IETF.RFC.`9112`.Field.Error) {
            try coder.serialize(field, into: &line)
            precondition(!line.contains { [0x0D, 0x0A, 0x00].contains($0.bitPattern) }, "a field holds CR, LF or NUL")
            var again = line[...]
            _ = try coder.parse(&again)
            precondition(again.isEmpty, "a written field line reads only in part")
        } catch {
            preconditionFailure("a written field line is refused: \(error)")
        }
    }
    return 0
}
