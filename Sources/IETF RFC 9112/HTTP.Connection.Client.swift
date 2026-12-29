public import IETF_RFC_9110

extension IETF.RFC.`9112`.Connection {

    @frozen public struct Client: Equatable {

        public private(set) var state: State

        public private(set) var expected: [IETF.RFC.`9110`.Method]

        public private(set) var closesAfterMessage: Bool

        public private(set) var closed: Bool

        public init() {
            self.state = .head
            self.expected = []
            self.closesAfterMessage = false
            self.closed = false
        }
    }
}

extension IETF.RFC.`9112`.Connection.Client {

    public var answering: IETF.RFC.`9110`.Method? {
        expected.first
    }

    public var outstanding: Int {
        expected.count
    }

    public var isReusable: Bool {
        switch state {
        case .head, .body: true
        case .tunnelled, .finished: false
        }
    }
}

extension IETF.RFC.`9112`.Connection.Client {

    public mutating func expect(_ method: IETF.RFC.`9110`.Method) {
        expected.append(method)
    }

    public mutating func apply(_ event: Event) throws(Error) {
        switch event {
        case .head(let head, let connection):
            guard case .head = state else { throw .unexpectedHead }
            guard !expected.isEmpty else { throw .responseWithoutRequest }
            let status = head.line.status
            if status.isInformational && status.code != 101 { return }
            expected.removeFirst()
            closesAfterMessage = !(connection ?? IETF.RFC.`9112`.Connection(options: [])).persists(over: head.line.version)
            state = head.length == .tunnel || status.code == 101 ? .tunnelled : .body(head.length)

        case .end:
            guard case .body = state else { throw .unexpectedEnd }
            finish()

        case .close:
            close()
        }
    }

    mutating func finish() {
        state = closesAfterMessage ? .finished : .head
        closesAfterMessage = false
    }

    mutating func close() {
        closed = true
        if case .body(.untilClose) = state {
            state = .finished
        }
    }
}

extension IETF.RFC.`9112`.Connection.Client: Swift.Hashable {}
