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

            var fieldLine = Line.start

            var targetStart: Int? = nil

            var targetEnded = false
        }
    }

    extension IETF.RFC.`9112`.Message.Frame.Section {

        typealias Bound = (limit: Cardinal, error: IETF.RFC.`9112`.Message.Error)

        mutating func end(
            of input: Span<Byte>,
            first: Bound?,
            rest: Bound,
            request: Bool = false,
            limits: IETF.RFC.`9112`.Message.Limits
        ) throws(IETF.RFC.`9112`.Message.Error) -> Int? {
            while index < input.count {
                let byte = input[index].bitPattern
                guard byte == 0x0D || byte == 0x0A else {
                    if first == nil || lines > 0 {
                        try field(byte, limits: limits)
                    } else if request {
                        try target(byte, limits: limits)
                    }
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
                fieldLine = .start
            }
            let opening = first != nil && lines == 0
            if opening, let first, index - lineStart > Int(clamping: first.limit) { throw first.error }
            if !opening, index - firstEnd > Int(clamping: rest.limit) { throw rest.error }
            return nil
        }

        private mutating func target(_ byte: UInt8, limits: IETF.RFC.`9112`.Message.Limits) throws(IETF.RFC.`9112`.Message.Error) {
            guard !targetEnded else { return }
            if byte == 0x20 {
                if targetStart == nil { targetStart = index + 1 } else { targetEnded = true }
            } else if let targetStart, index - targetStart >= Int(clamping: limits.requestTarget) {
                throw .requestTargetTooLong(limit: limits.requestTarget)
            }
        }

        private mutating func field(_ byte: UInt8, limits: IETF.RFC.`9112`.Message.Limits) throws(IETF.RFC.`9112`.Message.Error) {
            let blank = byte == 0x20 || byte == 0x09
            switch fieldLine {
            case .start:
                let before = firstEnd > 0 ? lines - 1 : lines
                guard before < Int(clamping: limits.fields) else { throw .tooManyFields(limit: limits.fields) }
                fieldLine = blank ? .blank : .name
                if !blank { try field(byte, limits: limits) }

            case .name:
                if byte == 0x3A {
                    fieldLine = .blank
                } else if index - lineStart >= Int(clamping: limits.fieldName) {
                    throw .fieldNameTooLong(limit: limits.fieldName)
                }

            case .blank:
                guard !blank else { return }
                fieldLine = .value(from: index)
                try field(byte, limits: limits)

            case .value(let start):
                guard index - start < Int(clamping: limits.fieldValue) else {
                    throw .fieldValueTooLong(limit: limits.fieldValue)
                }
            }
        }
    }
#endif
