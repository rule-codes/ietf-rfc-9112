#if Coder
    public import Byte
    import Cardinal
    public import IETF_RFC_9110
    public import Stream

    extension IETF.RFC.`9112`.Connection.Client {

        @frozen public struct Decoder: Sendable {

            public private(set) var connection: IETF.RFC.`9112`.Connection.Client

            public let limits: IETF.RFC.`9112`.Message.Limits

            public let policy: IETF.RFC.`9112`.Field.ObsFold.Policy

            var frame: IETF.RFC.`9112`.Message.Frame

            var informational: Int

            public init(
                limits: IETF.RFC.`9112`.Message.Limits = .default,
                policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .rejected
            ) {
                self.connection = IETF.RFC.`9112`.Connection.Client()
                self.limits = limits
                self.policy = policy
                self.frame = IETF.RFC.`9112`.Message.Frame()
                self.informational = 0
            }
        }
    }

    extension IETF.RFC.`9112`.Connection.Client.Decoder {

        public mutating func expect(_ method: IETF.RFC.`9110`.Method) {
            connection.expect(method)
        }
    }

    extension IETF.RFC.`9112`.Connection.Client.Decoder: Stream.Decoder {

        public mutating func decode(_ input: Span<Byte>) throws(Error) -> sending Stream.Decoded<Event> {
            switch frame.phase {
            case .tunnelled:
                return .more(consumed: 0)

            case .tunnel:
                frame.phase = .tunnelled
                return .message(.tunnel, consumed: 0)

            case .end(let trailers):
                try finish()
                return .message(.end(trailers), consumed: 0)

            case .head:
                return try head(input)

            case .length, .chunkLine, .chunkData, .chunkEnd, .trailers, .untilClose:
                let step: IETF.RFC.`9112`.Message.Frame.Step
                do throws(IETF.RFC.`9112`.Message.Error) {
                    step = try frame.body(input, limits: limits, policy: policy)
                } catch {
                    throw .message(error)
                }
                switch step {
                case .body(let bytes, let consumed):
                    return .message(.body(bytes), consumed: consumed)

                case .end(let trailers, let consumed):
                    try finish()
                    return .message(.end(trailers), consumed: consumed)

                case .framing(let consumed):
                    return consumed == 0 ? .more(consumed: 0) : .skipped(consumed: consumed)
                }
            }
        }

        public mutating func end(_ rest: Span<Byte>) throws(Error) -> sending Event? {
            switch frame.phase {
            case .tunnelled:
                return nil

            case .tunnel:
                frame.phase = .tunnelled
                return .tunnel

            case .head:
                guard rest.isEmpty else { throw .message(.cut) }
                return nil

            case .end(let trailers):
                guard rest.isEmpty else { throw .message(.cut) }
                try finish()
                return .end(trailers)

            case .untilClose:
                guard rest.isEmpty else { throw .message(.cut) }
                frame.phase = .head
                do throws(IETF.RFC.`9112`.Connection.Client.Error) {
                    try connection.apply(.close)
                } catch {
                    throw .connection(error)
                }
                return .end(IETF.RFC.`9110`.Message.Trailers())

            case .length, .chunkLine, .chunkData, .chunkEnd, .trailers:
                throw .message(.cut)
            }
        }
    }

    extension IETF.RFC.`9112`.Connection.Client.Decoder {

        mutating func head(_ input: Span<Byte>) throws(Error) -> Stream.Decoded<Event> {
            guard !input.isEmpty else { return .more(consumed: 0) }
            guard let method = connection.answering else { throw .connection(.responseWithoutRequest) }

            let bytes: [Byte]
            do throws(IETF.RFC.`9112`.Message.Error) {
                guard let found = try frame.head(input, limits: limits) else { return .more(consumed: 0) }
                bytes = found
            } catch {
                throw .message(error)
            }

            var cursor = ArraySlice(bytes)
            let head: IETF.RFC.`9112`.Response.Head
            do throws(IETF.RFC.`9112`.Response.Head.Error) {
                head = try IETF.RFC.`9112`.Response.Head.Coder<ArraySlice<Byte>, [Byte]>(answering: method, policy: policy)
                    .parse(&cursor)
            } catch {
                throw .message(.response(error))
            }

            let status = head.line.status
            if status.isInformational && status.code != 101 {
                guard informational < Int(clamping: limits.informational) else {
                    throw .message(.tooManyInformational(limit: limits.informational))
                }
                informational += 1
            } else {
                informational = 0
            }

            do throws(IETF.RFC.`9112`.Connection.Client.Error) {
                try connection.apply(.head(head, connection: Framing.connection(in: head.headers)))
            } catch {
                throw .connection(error)
            }

            switch connection.state {
            case .tunnelled: frame.phase = .tunnel
            case .body(let length): frame.open(length)
            case .head, .finished: frame.phase = .head
            }
            return .message(.head(head), consumed: bytes.count)
        }

        mutating func finish() throws(Error) {
            frame.phase = .head
            do throws(IETF.RFC.`9112`.Connection.Client.Error) {
                try connection.apply(.end)
            } catch {
                throw .connection(error)
            }
        }
    }
#endif
