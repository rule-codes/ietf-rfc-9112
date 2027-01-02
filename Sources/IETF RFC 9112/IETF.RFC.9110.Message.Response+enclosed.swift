#if Coder
    public import Byte
    public import IETF_RFC_9110
    import Stream

    extension IETF.RFC.`9110`.Message.Response where Content == [Byte] {

        public init(
            enclosed input: inout ArraySlice<Byte>,
            answering method: IETF.RFC.`9110`.Method,
            limits: IETF.RFC.`9112`.Message.Limits = .default
        ) throws(IETF.RFC.`9112`.Connection.Client.Decoder.Error) {
            var decoder = IETF.RFC.`9112`.Connection.Client.Decoder(limits: limits)
            decoder.expect(method)
            var head: IETF.RFC.`9112`.Response.Head?
            var content: [Byte] = []
            while true {
                let event: IETF.RFC.`9112`.Connection.Client.Decoder.Event
                switch try decoder.decode(input.span) {
                case .message(let decoded, let consumed):
                    input.removeFirst(consumed)
                    event = decoded

                case .skipped(let consumed):
                    input.removeFirst(consumed)
                    continue

                case .more(let consumed):
                    input.removeFirst(consumed)
                    guard let last = try decoder.end(input.span) else { throw .message(.cut) }
                    event = last
                }
                switch event {
                case .head(let read): head = read
                case .body(let bytes): content += bytes

                case .end(let trailers):
                    guard let head else { throw .message(.cut) }
                    self.init(
                        status: head.line.status,
                        reason: head.line.reason,
                        headers: head.headers,
                        content: head.length == .none ? nil : content,
                        trailers: trailers
                    )
                    return

                case .tunnel:
                    guard let head else { throw .message(.cut) }
                    self.init(status: head.line.status, reason: head.line.reason, headers: head.headers)
                    return
                }
            }
        }
    }
#endif
