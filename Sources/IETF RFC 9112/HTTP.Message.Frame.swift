#if Coder
    import Byte
    import Cardinal
    import Cursor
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
        ) throws(IETF.RFC.`9112`.Message.Error) -> Int? {
            try section.end(
                of: input,
                first: (limits.startLine, .headSectionTooLong(limit: limits.startLine)),
                rest: (limits.fieldSection, .headSectionTooLong(limit: limits.fieldSection)),
                request: request,
                limits: limits
            )
        }

        mutating func open(_ length: IETF.RFC.`9112`.Message.Body.Length) {
            switch length {
            case .none, .length(.zero): phase = .end(IETF.RFC.`9110`.Message.Trailers())
            case .length(let count): phase = .body(.length(count))
            case .chunked: phase = .body(.chunkLine)
            case .untilClose, .tunnel: phase = .body(.untilClose)
            }
        }

        mutating func read(
            _ start: Body,
            _ input: Span<Byte>,
            limits: IETF.RFC.`9112`.Message.Limits,
            policy: IETF.RFC.`9112`.Field.ObsFold.Policy
        ) throws(IETF.RFC.`9112`.Message.Error) -> Step {
            var body = start
            var rest = input
            while true {
                switch body {
                case .length(let remaining):
                    let part = rest.extracting(first: remaining)
                    guard !part.isEmpty else { return .framing(consumed: input.count - rest.count) }
                    let left = remaining.subtract.saturating(Cardinal(part.count.magnitude))
                    phase = left == .zero ? .end(IETF.RFC.`9110`.Message.Trailers()) : .body(.length(left))
                    let bytes = piece(part)
                    rest = rest.extracting(droppingFirst: remaining)
                    return .body(bytes, consumed: input.count - rest.count)

                case .chunkData(let remaining):
                    let part = rest.extracting(first: remaining)
                    guard !part.isEmpty else { return .framing(consumed: input.count - rest.count) }
                    let left = remaining.subtract.saturating(Cardinal(part.count.magnitude))
                    phase = .body(left == .zero ? .chunkEnd : .chunkData(left))
                    let bytes = piece(part)
                    rest = rest.extracting(droppingFirst: remaining)
                    return .body(bytes, consumed: input.count - rest.count)

                case .untilClose:
                    guard !rest.isEmpty else { return .framing(consumed: input.count) }
                    return .body(piece(rest), consumed: input.count)

                case .chunkEnd:
                    guard rest.count > 0 else { return .framing(consumed: input.count - rest.count) }
                    guard rest[0].bitPattern == 0x0D else { throw .chunked(.missingCRLF) }
                    guard rest.count > 1 else { return .framing(consumed: input.count - rest.count) }
                    guard rest[1].bitPattern == 0x0A else { throw .chunked(.missingCRLF) }
                    rest = rest.extracting(droppingFirst: 2 as Cardinal)
                    body = .chunkLine

                case .chunkLine:
                    guard let chunk = try Self.chunk(rest, limit: limits.chunkLine) else {
                        return .framing(consumed: input.count - rest.count)
                    }
                    rest = rest.extracting(droppingFirst: chunk.length)
                    body = chunk.size == .zero ? .trailers : .chunkData(chunk.size)

                case .trailers:
                    guard
                        let end = try section.end(
                            of: rest,
                            first: nil,
                            rest: (limits.trailerSection, .trailerSectionTooLong(limit: limits.trailerSection)),
                            limits: limits
                        )
                    else { return .framing(consumed: input.count - rest.count) }
                    let trailers = try Self.trailers(rest.extracting(0..<end), policy: policy)
                    phase = .head
                    rest = rest.extracting(droppingFirst: Cardinal(end.magnitude))
                    return .end(trailers, consumed: input.count - rest.count)
                }
                phase = .body(body)
            }
        }
    }

    extension IETF.RFC.`9112`.Message.Frame {

        mutating func piece(_ input: Span<Byte>) -> [Byte] {
            piece.removeAll(keepingCapacity: true)
            piece.reserveCapacity(input.count)
            for index in input.indices { piece.append(input[index]) }
            return piece
        }

        static func chunk(_ input: Span<Byte>, limit: Cardinal) throws(IETF.RFC.`9112`.Message.Error) -> (size: Cardinal, length: Cardinal)? {
            let bound = Int(clamping: limit)
            if !input.isEmpty {
                let first = input[0].bitPattern
                guard first == 0x0D || first == 0x0A || Scanning.hexadecimal(first) != nil else {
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
            let line = input.extracting(0..<end)
            guard let size = Scanning.chunkSize(line) else { throw .chunked(.invalidChunkSize) }
            guard Scanning.isChunkExtension(line) else { throw .chunked(.invalidExtension) }
            return (Cardinal(size.magnitude), Cardinal((end + 2).magnitude))
        }

        static func trailers(
            _ bytes: Span<Byte>,
            policy: IETF.RFC.`9112`.Field.ObsFold.Policy
        ) throws(IETF.RFC.`9112`.Message.Error) -> IETF.RFC.`9110`.Message.Trailers {
            var input = Cursor.Span(bytes)
            var fields: [IETF.RFC.`9110`.Field] = []
            while !Scanning.terminator(&input) {
                if fields.isEmpty { fields.reserveCapacity(8) }
                do throws(IETF.RFC.`9112`.Field.Error) {
                    fields.append(try IETF.RFC.`9112`.Field.Coder<Cursor.Span<Byte>, [Byte]>(policy: policy).parse(&input))
                } catch {
                    throw .trailer(error)
                }
                _ = Scanning.terminator(&input)
            }
            return IETF.RFC.`9110`.Message.Trailers(fields)
        }
    }
#endif
