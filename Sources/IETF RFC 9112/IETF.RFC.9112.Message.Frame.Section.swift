#if Coder
    import Byte
    import Cardinal
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Frame {

        struct Section {

            var index = 0

            var lineStart = 0

            var lines = 0

            var firstEnd = 0
        }
    }

    extension IETF.RFC.`9112`.Message.Frame.Section {

        typealias Bound = (limit: Cardinal, error: IETF.RFC.`9112`.Message.Error)

        mutating func end(of input: Span<Byte>, first: Bound?, rest: Bound) throws(IETF.RFC.`9112`.Message.Error) -> Int? {
            while index < input.count {
                let byte = input[index].bitPattern
                guard byte == 0x0D || byte == 0x0A else {
                    index += 1
                    continue
                }
                var terminator = 1
                if byte == 0x0D {
                    guard index + 1 < input.count else { break }
                    guard input[index + 1].bitPattern == 0x0A else { throw .bareCarriageReturn }
                    terminator = 2
                }
                let length = index - lineStart
                let opening = first != nil && lines == 0
                if opening, let first, length > Int(clamping: first.limit) { throw first.error }
                index += terminator
                if opening { firstEnd = index }
                if !opening && length == 0 {
                    guard index - firstEnd <= Int(clamping: rest.limit) else { throw rest.error }
                    let end = index
                    self = Self()
                    return end
                }
                lines += 1
                lineStart = index
            }
            let opening = first != nil && lines == 0
            if opening, let first, index - lineStart > Int(clamping: first.limit) { throw first.error }
            if !opening, index - firstEnd > Int(clamping: rest.limit) { throw rest.error }
            return nil
        }
    }
#endif
