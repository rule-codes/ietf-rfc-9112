#if Coder
    public import Byte
    import Cardinal
    public import IETF_RFC_9110
    public import Stream

    extension IETF.RFC.`9112`.Connection.Server {

        @frozen public struct Decoder {

            public private(set) var connection: IETF.RFC.`9112`.Connection.Server

            public let limits: IETF.RFC.`9112`.Message.Limits

            public let policy: IETF.RFC.`9112`.Field.ObsFold.Policy

            public let targets: IETF.RFC.`9112`.Request.Target.Policy

            var frame: IETF.RFC.`9112`.Message.Frame

            public init(
                limits: IETF.RFC.`9112`.Message.Limits = .default,
                policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .rejected,
                targets: IETF.RFC.`9112`.Request.Target.Policy = .rejected
            ) {
                self.connection = IETF.RFC.`9112`.Connection.Server()
                self.limits = limits
                self.policy = policy
                self.targets = targets
                self.frame = IETF.RFC.`9112`.Message.Frame()
            }
        }
    }

    extension IETF.RFC.`9112`.Connection.Server.Decoder: Stream.Decoder {

        public mutating func decode(_ input: Span<Byte>) throws(Error) -> sending Stream.Decoded<Event> {
            switch frame.phase {
            case .end(let trailers):
                try finish()
                return .message(.end(trailers), consumed: 0)

            case .head:
                return try head(input)

            case .tunnel, .tunnelled:
                return .more(consumed: 0)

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
            case .head, .tunnel, .tunnelled:
                guard rest.isEmpty else { throw .message(.cut) }
                return nil

            case .end(let trailers):
                guard rest.isEmpty else { throw .message(.cut) }
                try finish()
                return .end(trailers)

            case .length, .chunkLine, .chunkData, .chunkEnd, .trailers, .untilClose:
                throw .message(.cut)
            }
        }
    }

    extension IETF.RFC.`9112`.Connection.Server.Decoder {

        mutating func head(_ input: Span<Byte>) throws(Error) -> Stream.Decoded<Event> {
            guard !input.isEmpty else { return .more(consumed: 0) }
            if frame.fresh {
                if input[0].bitPattern == 0x0A { return .skipped(consumed: 1) }
                if input[0].bitPattern == 0x0D {
                    guard input.count > 1 else { return .more(consumed: 0) }
                    if input[1].bitPattern == 0x0A { return .skipped(consumed: 2) }
                }
            }

            let bytes: [Byte]
            do throws(IETF.RFC.`9112`.Message.Error) {
                guard let found = try frame.head(input, limits: limits, request: true) else { return .more(consumed: 0) }
                bytes = found
            } catch {
                throw .message(error)
            }

            var cursor = ArraySlice(bytes)
            let head: IETF.RFC.`9112`.Request.Head
            do throws(IETF.RFC.`9112`.Request.Head.Error) {
                head = try IETF.RFC.`9112`.Request.Head.Coder<ArraySlice<Byte>, [Byte]>(policy: policy, targets: targets).parse(&cursor)
            } catch {
                throw .message(.request(error))
            }

            do throws(IETF.RFC.`9112`.Connection.Server.Error) {
                try connection.apply(.head(head, connection: Framing.connection(in: head.headers)))
            } catch {
                throw .connection(error)
            }

            frame.open(head.length)
            return .message(.head(head), consumed: bytes.count)
        }

        mutating func finish() throws(Error) {
            frame.phase = .head
            do throws(IETF.RFC.`9112`.Connection.Server.Error) {
                try connection.apply(.end)
            } catch {
                throw .connection(error)
            }
        }
    }
#endif
