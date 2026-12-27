#if Coder
    import Byte
    import Cardinal
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Frame {

        struct Section {

            var index = 0

            var lineStart = 0

            var lines = 0

            var fields = 0

            var valueStart = 0

            var firstEnd = 0

            var fieldLine = Line.start

            var targetStart = 0

            var spaces = 0
        }
    }

    extension IETF.RFC.`9112`.Message.Frame.Section {

        typealias Bound = (limit: Cardinal, error: IETF.RFC.`9112`.Message.Error)

        mutating func bytes(
            of input: Span<Byte>,
            first: Bound?,
            rest: Bound,
            request: Bool = false,
            limits: IETF.RFC.`9112`.Message.Limits
        ) throws(IETF.RFC.`9112`.Message.Error) -> [Byte]? {
            while index < input.count {
                let byte = input[index].bitPattern
                guard byte == 0x0D || byte == 0x0A else {
                    if first == nil || lines > 0 {
                        try field(byte, limits: limits)
                    } else if request {
                        try requestLine(input, limits: limits)
                    }
                    index += 1
                    continue
                }
                if byte == 0x0D {
                    guard index + 1 < input.count else { break }
                    guard input[index + 1].bitPattern == 0x0A else { throw .bareCarriageReturn }
                }
                let length = index &- lineStart
                let opening = first != nil && lines == 0
                if opening, let first, length > Int(clamping: first.limit) { throw first.error }
                if byte == 0x0D { index += 1 }
                index += 1
                if opening { firstEnd = index }
                if !opening && length == 0 {
                    guard index &- firstEnd <= Int(clamping: rest.limit) else { throw rest.error }
                    let head = input.extracting(first: Cardinal(index.magnitude))
                    var bytes: [Byte] = []
                    bytes.reserveCapacity(head.count)
                    for index in head.indices { bytes.append(head[index]) }
                    self = Self()
                    return bytes
                }
                lines += 1
                lineStart = index
                fieldLine = .start
            }
            let opening = first != nil && lines == 0
            if opening, let first, index &- lineStart > Int(clamping: first.limit) { throw first.error }
            if !opening, index &- firstEnd > Int(clamping: rest.limit) { throw rest.error }
            return nil
        }

        private mutating func requestLine(
            _ input: Span<Byte>,
            limits: IETF.RFC.`9112`.Message.Limits
        ) throws(IETF.RFC.`9112`.Message.Error) {
            let byte = input[index].bitPattern
            if byte == 0x20 {
                guard index > 0 else { throw .request(.line(.emptyMethod)) }
                spaces += 1
                targetStart = index + 1
            } else if spaces == 0, !IETF.RFC.`9110`.Token.isTchar(byte) {
                let method = String(decoding: (0...index).map { input[$0].bitPattern }, as: UTF8.self)
                throw .request(.line(.invalidMethod(method)))
            } else if spaces == 1, index &- targetStart >= Int(clamping: limits.requestTarget) {
                throw .requestTargetTooLong(limit: limits.requestTarget)
            }
        }

        private mutating func field(_ byte: UInt8, limits: IETF.RFC.`9112`.Message.Limits) throws(IETF.RFC.`9112`.Message.Error) {
            let blank = byte == 0x20 || byte == 0x09
            switch fieldLine {
            case .start:
                guard fields < Int(clamping: limits.fields) else { throw .tooManyFields(limit: limits.fields) }
                fields += 1
                fieldLine = blank ? .blank : .name
                try field(byte, limits: limits)

            case .name:
                if byte == 0x3A {
                    fieldLine = .blank
                } else if index &- lineStart >= Int(clamping: limits.fieldName) {
                    throw .fieldNameTooLong(limit: limits.fieldName)
                }

            case .blank:
                guard !blank else { return }
                fieldLine = .value
                valueStart = index
                try field(byte, limits: limits)

            case .value:
                guard index &- valueStart < Int(clamping: limits.fieldValue) else {
                    throw .fieldValueTooLong(limit: limits.fieldValue)
                }
            }
        }
    }
#endif
