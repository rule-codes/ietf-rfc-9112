#if Coder
    import Byte
    import Cardinal
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message {

        @usableFromInline
        struct Frame: Sendable {

            var phase: Phase = .head

            var section = Section()
        }
    }

    extension IETF.RFC.`9112`.Message.Frame {

        var fresh: Bool { section.index == 0 }

        mutating func head(_ input: Span<Byte>, limits: IETF.RFC.`9112`.Message.Limits) throws(IETF.RFC.`9112`.Message.Error) -> [Byte]? {
            guard
                let end = try section.end(
                    of: input,
                    first: (limits.startLine, .headSectionTooLong(limit: limits.startLine)),
                    rest: (limits.fieldSection, .headSectionTooLong(limit: limits.fieldSection))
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
                    return .body(Self.bytes(input, offset..<offset + count), consumed: offset + count)

                case .chunkData(let remaining):
                    let count = min(remaining, input.count - offset)
                    guard count > 0 else { return .framing(consumed: offset) }
                    phase = count == remaining ? .chunkEnd : .chunkData(remaining - count)
                    return .body(Self.bytes(input, offset..<offset + count), consumed: offset + count)

                case .untilClose:
                    guard offset < input.count else { return .framing(consumed: offset) }
                    return .body(Self.bytes(input, offset..<input.count), consumed: input.count)

                case .chunkEnd:
                    guard offset < input.count else { return .framing(consumed: offset) }
                    if input[offset].bitPattern == 0x0D {
                        guard offset + 1 < input.count else { return .framing(consumed: offset) }
                        guard input[offset + 1].bitPattern == 0x0A else { throw .chunked(.missingCRLF) }
                        offset += 2
                    } else {
                        guard input[offset].bitPattern == 0x0A else { throw .chunked(.missingCRLF) }
                        offset += 1
                    }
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
                            rest: (limits.trailerSection, .trailerSectionTooLong(limit: limits.trailerSection))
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

        static func bytes(_ input: Span<Byte>, _ range: Range<Int>) -> [Byte] {
            var bytes: [Byte] = []
            bytes.reserveCapacity(range.count)
            for index in range { bytes.append(input[index]) }
            return bytes
        }

        static func chunk(_ input: Span<Byte>, limit: Cardinal) throws(IETF.RFC.`9112`.Message.Error) -> (size: Int, length: Int)? {
            let bound = Int(clamping: limit)
            var feed = 0
            while feed < input.count, input[feed].bitPattern != 0x0A { feed += 1 }
            guard feed < input.count else {
                var pending = input.count
                if let last = input.indices.last, input[last].bitPattern == 0x0D { pending = last }
                guard pending <= bound else { throw .chunkLineTooLong(limit: limit) }
                return nil
            }
            var end = feed
            if end > 0, input[end - 1].bitPattern == 0x0D { end -= 1 }
            guard end <= bound else { throw .chunkLineTooLong(limit: limit) }
            let line = bytes(input, 0..<end)
            guard !line.contains(where: { $0.bitPattern == 0x0D }) else { throw .bareCarriageReturn }
            let parts = Scanning.text(line).split(separator: ";", maxSplits: 1, omittingEmptySubsequences: false)
            guard let first = parts.first else { throw .chunked(.invalidChunkSize) }
            let text = Scanning.trimmed(String(first))
            guard !text.isEmpty, text.utf8.allSatisfy(Self.hexadecimal), let size = Int(text, radix: 16) else {
                throw .chunked(.invalidChunkSize)
            }
            return (size, feed + 1)
        }

        static func hexadecimal(_ byte: UInt8) -> Bool {
            switch byte {
            case 0x30...0x39, 0x41...0x46, 0x61...0x66: true
            default: false
            }
        }

        static func trailers(
            _ bytes: [Byte],
            policy: IETF.RFC.`9112`.Field.ObsFold.Policy
        ) throws(IETF.RFC.`9112`.Message.Error) -> IETF.RFC.`9110`.Message.Trailers {
            var input = ArraySlice(bytes)
            var fields: [IETF.RFC.`9110`.Field] = []
            while !Scanning.terminator(&input) {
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
