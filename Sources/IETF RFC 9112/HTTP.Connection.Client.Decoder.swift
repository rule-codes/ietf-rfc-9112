#if Coder
    public import Byte
    import Cardinal
    import Cursor
    public import IETF_RFC_9110
    public import Stream

    extension IETF.RFC.`9112`.Connection.Client {

        @frozen public struct Decoder {

            public private(set) var connection: IETF.RFC.`9112`.Connection.Client

            public let limits: IETF.RFC.`9112`.Message.Limits

            public let policy: IETF.RFC.`9112`.Field.ObsFold.Policy

            var frame: IETF.RFC.`9112`.Message.Frame

            var informational: Int

            var tunnel: Tunnel?

            public init(
                limits: IETF.RFC.`9112`.Message.Limits = .default,
                policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .rejected
            ) {
                self.connection = IETF.RFC.`9112`.Connection.Client()
                self.limits = limits
                self.policy = policy
                self.frame = IETF.RFC.`9112`.Message.Frame()
                self.informational = 0
                self.tunnel = nil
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
            switch tunnel {
            case .opened:
                tunnel = .announced
                return .message(.tunnel, consumed: 0)

            case .announced:
                return .more(consumed: 0)

            case nil:
                break
            }
            switch frame.phase {
            case .end(let trailers):
                finish()
                return .message(.end(trailers), consumed: 0)

            case .head:
                return try head(input)

            case .body(let body):
                let step: IETF.RFC.`9112`.Message.Frame.Step
                do throws(IETF.RFC.`9112`.Message.Error) {
                    step = try frame.read(body, input, limits: limits, policy: policy)
                } catch {
                    throw .message(error)
                }
                switch step {
                case .body(let bytes, let consumed):
                    return .message(.body(bytes), consumed: consumed)

                case .end(let trailers, let consumed):
                    finish()
                    return .message(.end(trailers), consumed: consumed)

                case .framing(let consumed):
                    return consumed == 0 ? .more(consumed: 0) : .skipped(consumed: consumed)
                }
            }
        }

        public mutating func end(_ rest: Span<Byte>) throws(Error) -> sending Event? {
            switch tunnel {
            case .opened:
                tunnel = .announced
                return .tunnel

            case .announced:
                return nil

            case nil:
                break
            }
            guard rest.isEmpty else { throw .message(.cut) }
            switch frame.phase {
            case .head:
                return nil

            case .end(let trailers):
                finish()
                return .end(trailers)

            case .body(.untilClose):
                frame.phase = .head
                connection.close()
                return .end(IETF.RFC.`9110`.Message.Trailers())

            case .body:
                throw .message(.cut)
            }
        }
    }

    extension IETF.RFC.`9112`.Connection.Client.Decoder {

        mutating func head(_ input: Span<Byte>) throws(Error) -> Stream.Decoded<Event> {
            guard !input.isEmpty else { return .more(consumed: 0) }
            guard let method = connection.answering else { throw .connection(.responseWithoutRequest) }

            let end: Int
            do throws(IETF.RFC.`9112`.Message.Error) {
                guard let found = try frame.head(input, limits: limits) else { return .more(consumed: 0) }
                end = found
            } catch {
                throw .message(error)
            }

            var cursor = Cursor.Span(input.extracting(0..<end))
            let head: IETF.RFC.`9112`.Response.Head
            do throws(IETF.RFC.`9112`.Response.Head.Error) {
                head = try IETF.RFC.`9112`.Response.Head.Coder<Cursor.Span<Byte>, [Byte]>(answering: method, policy: policy)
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
            case .tunnelled: tunnel = .opened
            case .body(let length): frame.open(length)
            case .head, .finished: break
            }
            return .message(.head(head), consumed: end)
        }

        mutating func finish() {
            frame.phase = .head
            connection.finish()
        }
    }
#endif
