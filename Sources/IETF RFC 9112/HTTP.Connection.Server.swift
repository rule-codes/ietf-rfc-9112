import IETF_RFC_9110

extension IETF.RFC.`9112`.Connection {

    @frozen public struct Server: Equatable {

        public private(set) var state: State

        public private(set) var closesAfterMessage: Bool

        public private(set) var closed: Bool

        public init() {
            self.state = .head
            self.closesAfterMessage = false
            self.closed = false
        }
    }
}

extension IETF.RFC.`9112`.Connection.Server {

    public var isReusable: Bool {
        switch state {
        case .head, .body: true
        case .finished: false
        }
    }

    public var isReadingBody: Bool {
        switch state {
        case .body: true
        case .head, .finished: false
        }
    }
}

extension IETF.RFC.`9112`.Connection.Server {

    public mutating func apply(_ event: Event) throws(Error) {
        switch event {
        case .head(let head, let connection):
            guard case .head = state else { throw .unexpectedHead }
            switch head.length {
            case .untilClose, .tunnel: throw .closeDelimitedRequest
            case .none, .length, .chunked: break
            }
            closesAfterMessage =
                head.line.method == .connect
                || !(connection ?? IETF.RFC.`9112`.Connection(options: [])).persists(over: head.line.version)
            state = .body(head.length)

        case .end:
            guard case .body = state else { throw .unexpectedEnd }
            finish()

        case .close:
            closed = true
            state = .finished
        }
    }

    mutating func finish() {
        state = closesAfterMessage ? .finished : .head
        closesAfterMessage = false
    }
}

extension IETF.RFC.`9112`.Connection.Server: Swift.Hashable {}
