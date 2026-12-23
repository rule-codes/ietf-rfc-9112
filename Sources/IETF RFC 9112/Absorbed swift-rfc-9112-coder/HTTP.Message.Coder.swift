#if Coder
    public import Byte
    import Cardinal
    import Cursor
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message {

        @frozen public struct Coder: ~Copyable {

            private var buffer: [Byte]

            public let limits: Limits

            public let policy: IETF.RFC.`9112`.Field.ObsFold.Policy

            public init(
                limits: Limits = .default,
                policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .rejected
            ) {
                self.buffer = []
                self.limits = limits
                self.policy = policy
            }
        }
    }

    extension IETF.RFC.`9112`.Message.Coder {

        public var unconsumed: Int { buffer.count }

        public mutating func append(
            _ bytes: [Byte],
            accumulating phase: Phase
        ) throws(Error) {
            let budget = phase.budget(under: limits)
            guard buffer.count + bytes.count <= Int(clamping: budget) else {
                throw phase.overrun(of: budget)
            }
            buffer.append(contentsOf: bytes)
        }

        public mutating func take() -> [Byte] {
            defer { buffer.removeAll(keepingCapacity: true) }
            return buffer
        }

        public consuming func surrender() -> [Byte] {
            buffer
        }

        public consuming func finish() -> Terminal {
            buffer.isEmpty ? .clean : .truncated(unconsumed: buffer.count)
        }
    }

    extension IETF.RFC.`9112`.Message.Coder {

        public mutating func request() throws(Error) -> IETF.RFC.`9112`.Request.Head? {
            guard let end = try head() else { return nil }

            var input = buffer[..<end]
            let head: IETF.RFC.`9112`.Request.Head
            do throws(IETF.RFC.`9112`.Request.Head.Error) {
                head = try IETF.RFC.`9112`.Request.Head.Coder<ArraySlice<Byte>, [Byte]>(policy: policy)
                    .parse(&input)
            } catch {
                throw .request(error)
            }

            buffer.removeFirst(end)
            return head
        }

        public mutating func response(
            answering method: IETF.RFC.`9110`.Method
        ) throws(Error) -> IETF.RFC.`9112`.Response.Head? {
            guard let end = try head() else { return nil }

            var input = buffer[..<end]
            let head: IETF.RFC.`9112`.Response.Head
            do throws(IETF.RFC.`9112`.Response.Head.Error) {
                head = try IETF.RFC.`9112`.Response.Head.Coder<ArraySlice<Byte>, [Byte]>(
                    answering: method,
                    policy: policy
                ).parse(&input)
            } catch {
                throw .response(error)
            }

            buffer.removeFirst(end)
            return head
        }

        private borrowing func head() throws(Error) -> Int? {
            var index = 0
            var lineStart = 0
            var first = true

            scan: while index < buffer.count {
                let byte = buffer[index].bitPattern

                if byte == 0x0D {
                    guard index + 1 < buffer.count else { break scan }
                    guard buffer[index + 1].bitPattern == 0x0A else { throw .bareCarriageReturn }
                    let empty = index == lineStart
                    try measure(index - lineStart, first: first)
                    index += 2
                    if empty { return try within(index) }
                    lineStart = index
                    first = false
                    continue
                }

                if byte == 0x0A {
                    let empty = index == lineStart
                    try measure(index - lineStart, first: first)
                    index += 1
                    if empty { return try within(index) }
                    lineStart = index
                    first = false
                    continue
                }

                index += 1
            }

            guard buffer.count <= Int(clamping: limits.headSection) else {
                throw .headSectionTooLong(limit: limits.headSection)
            }
            return nil
        }

        private borrowing func measure(_ length: Int, first: Bool) throws(Error) {
            guard first, length > Int(clamping: limits.startLine) else { return }
            throw .headSectionTooLong(limit: limits.startLine)
        }

        private borrowing func within(_ octets: Int) throws(Error) -> Int {
            guard octets <= Int(clamping: limits.headSection) else {
                throw .headSectionTooLong(limit: limits.headSection)
            }
            return octets
        }
    }

    extension IETF.RFC.`9112`.Message.Coder {

        public mutating func body(
            _ length: IETF.RFC.`9112`.Message.Body.Length
        ) throws(Error) -> IETF.RFC.`9112`.Message.Body? {
            switch length {
            case .none:
                return IETF.RFC.`9112`.Message.Body(content: [])

            case .length(let expected):
                guard expected <= limits.body else { throw .bodyTooLong(limit: limits.body) }
                let count = Int(clamping: expected)
                guard buffer.count >= count else { return nil }
                let content = Array(buffer[..<count])
                buffer.removeFirst(count)
                return IETF.RFC.`9112`.Message.Body(content: content)

            case .chunked:
                var input = ArraySlice(buffer)
                let result: IETF.RFC.`9112`.Transfer.Coding.Chunked.Result
                do throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
                    result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
                } catch {
                    switch error {
                    case .incompleteChunk, .invalidFormat: return nil
                    case .invalidChunkSize, .missingCRLF: throw .chunked(error)
                    }
                }

                guard result.data.count <= Int(clamping: limits.body) else {
                    throw .bodyTooLong(limit: limits.body)
                }

                buffer.removeFirst(buffer.count - input.count)
                return IETF.RFC.`9112`.Message.Body(
                    content: result.data,
                    trailers: IETF.RFC.`9110`.Message.Trailers(result.trailers)
                )

            case .untilClose, .tunnel:
                return nil
            }
        }
    }

    extension IETF.RFC.`9112`.Message.Coder: Swift.Equatable {}
    extension IETF.RFC.`9112`.Message.Coder: Swift.Hashable {}
#endif
