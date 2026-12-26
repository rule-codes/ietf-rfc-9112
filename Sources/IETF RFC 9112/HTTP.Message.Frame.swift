#if Coder
    import Byte
    import Cardinal
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message {

        @usableFromInline
        struct Frame: Sendable {

            var phase: Phase = .head

            var section = Section()

            var piece: [Byte] = []
        }
    }

    extension IETF.RFC.`9112`.Message.Frame {

        var fresh: Bool { section.index == 0 }

        mutating func head(
            _ input: Span<Byte>,
            limits: IETF.RFC.`9112`.Message.Limits,
            request: Bool = false
        ) throws(IETF.RFC.`9112`.Message.Error) -> [Byte]? {
            guard
                let end = try section.end(
                    of: input,
                    first: (limits.startLine, .headSectionTooLong(limit: limits.startLine)),
                    rest: (limits.fieldSection, .headSectionTooLong(limit: limits.fieldSection)),
                    request: request,
                    limits: limits
                )
            else { return nil }
            return Self.bytes(input, 0..<end)
        }

        mutating func open(_ length: IETF.RFC.`9112`.Message.Body.Length) {
            switch length {
            case .none: phase = .end(IETF.RFC.`9110`.Message.Trailers())
            case .length(let count): phase = count == .zero ? .end(IETF.RFC.`9110`.Message.Trailers()) : .length(Int(clamping: count))
            case .chunked: phase = .chunkLine
            case .untilClose: phase = .untilClose
            case .tunnel: phase = .tunnel
            }
        }

        mutating func body(
            _ input: Span<Byte>,
            limits: IETF.RFC.`9112`.Message.Limits,
            policy: IETF.RFC.`9112`.Field.ObsFold.Policy
        ) throws(IETF.RFC.`9112`.Message.Error) -> Step {
            var offset = 0
            while true {
                switch phase {
                case .length(let remaining):
                    let count = min(remaining, input.count - offset)
                    guard count > 0 else { return .framing(consumed: offset) }
                    phase = count == remaining ? .end(IETF.RFC.`9110`.Message.Trailers()) : .length(remaining - count)
                    return .body(piece(input, offset..<offset + count), consumed: offset + count)

                case .chunkData(let remaining):
                    let count = min(remaining, input.count - offset)
                    guard count > 0 else { return .framing(consumed: offset) }
                    phase = count == remaining ? .chunkEnd : .chunkData(remaining - count)
                    return .body(piece(input, offset..<offset + count), consumed: offset + count)

                case .untilClose:
                    guard offset < input.count else { return .framing(consumed: offset) }
                    return .body(piece(input, offset..<input.count), consumed: input.count)

                case .chunkEnd:
                    guard offset < input.count else { return .framing(consumed: offset) }
                    guard input[offset].bitPattern == 0x0D else { throw .chunked(.missingCRLF) }
                    guard offset + 1 < input.count else { return .framing(consumed: offset) }
                    guard input[offset + 1].bitPattern == 0x0A else { throw .chunked(.missingCRLF) }
                    offset += 2
                    phase = .chunkLine

                case .chunkLine:
                    guard let chunk = try Self.chunk(input.extracting(offset...), limit: limits.chunkLine) else {
                        return .framing(consumed: offset)
                    }
                    offset += chunk.length
                    phase = chunk.size == 0 ? .trailers : .chunkData(chunk.size)

                case .trailers:
                    let rest = input.extracting(offset...)
                    guard
                        let end = try section.end(
                            of: rest,
                            first: nil,
                            rest: (limits.trailerSection, .trailerSectionTooLong(limit: limits.trailerSection)),
                            limits: limits
                        )
                    else { return .framing(consumed: offset) }
                    let trailers = try Self.trailers(Self.bytes(rest, 0..<end), policy: policy)
                    phase = .head
                    return .end(trailers, consumed: offset + end)

                case .head, .end, .tunnel, .tunnelled:
                    return .framing(consumed: offset)
                }
            }
        }
    }

    extension IETF.RFC.`9112`.Message.Frame {

        mutating func piece(_ input: Span<Byte>, _ range: Range<Int>) -> [Byte] {
            piece.removeAll(keepingCapacity: true)
            piece.reserveCapacity(range.count)
            for index in range { piece.append(input[index]) }
            return piece
        }

        static func bytes(_ input: Span<Byte>, _ range: Range<Int>) -> [Byte] {
            var bytes: [Byte] = []
            bytes.reserveCapacity(range.count)
            for index in range { bytes.append(input[index]) }
            return bytes
        }

        static func chunk(_ input: Span<Byte>, limit: Cardinal) throws(IETF.RFC.`9112`.Message.Error) -> (size: Int, length: Int)? {
            let bound = Int(clamping: limit)
            if !input.isEmpty {
                let first = input[0].bitPattern
                guard first == 0x0D || first == 0x0A || Scanning.isHexadecimal(first) else {
                    throw .chunked(.invalidChunkSize)
                }
            }
            var end = 0
            while end < input.count, input[end].bitPattern != 0x0D, input[end].bitPattern != 0x0A { end += 1 }
            guard end <= bound else { throw .chunkLineTooLong(limit: limit) }
            guard end < input.count else { return nil }
            guard input[end].bitPattern == 0x0D else { throw .chunked(.missingCRLF) }
            guard end + 1 < input.count else { return nil }
            guard input[end + 1].bitPattern == 0x0A else { throw .bareCarriageReturn }
            guard let size = Scanning.chunkSize(input.extracting(0..<end)) else { throw .chunked(.invalidChunkSize) }
            return (size, end + 2)
        }

        static func trailers(
            _ bytes: [Byte],
            policy: IETF.RFC.`9112`.Field.ObsFold.Policy
        ) throws(IETF.RFC.`9112`.Message.Error) -> IETF.RFC.`9110`.Message.Trailers {
            var input = ArraySlice(bytes)
            var fields: [IETF.RFC.`9110`.Field] = []
            while !Scanning.terminator(&input) {
                if fields.isEmpty { fields.reserveCapacity(8) }
                do throws(IETF.RFC.`9112`.Field.Error) {
                    fields.append(try IETF.RFC.`9112`.Field.Coder<ArraySlice<Byte>, [Byte]>(policy: policy).parse(&input))
                } catch {
                    throw .trailer(error)
                }
                guard Scanning.terminator(&input) else { throw .chunked(.invalidFormat) }
            }
            return IETF.RFC.`9110`.Message.Trailers(fields)
        }
    }
#endif
