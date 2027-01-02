#if Coder
    public import Byte
    public import IETF_RFC_9110
    import Stream

    extension IETF.RFC.`9110`.Message.Request where Content == [Byte] {

        public init(
            enclosed input: inout ArraySlice<Byte>,
            limits: IETF.RFC.`9112`.Message.Limits = .default
        ) throws(IETF.RFC.`9112`.Connection.Server.Decoder.Error) {
            var decoder = IETF.RFC.`9112`.Connection.Server.Decoder(limits: limits)
            var head: IETF.RFC.`9112`.Request.Head?
            var content: [Byte] = []
            while true {
                let event: IETF.RFC.`9112`.Connection.Server.Decoder.Event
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
                        method: head.line.method,
                        target: head.line.target.semantic,
                        headers: head.headers,
                        content: head.length == .none ? nil : content,
                        trailers: trailers
                    )
                    return
                }
            }
        }
    }
#endif
