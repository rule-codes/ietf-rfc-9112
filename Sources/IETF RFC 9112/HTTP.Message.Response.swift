public import IETF_RFC_9110

extension IETF.RFC.`9112`.Message {
    @frozen public struct Response<Content> {
        public var version: IETF.RFC.`9110`.Version
        public var status: IETF.RFC.`9110`.Status
        public var reason: IETF.RFC.`9110`.Status.Reason?
        public var headers: IETF.RFC.`9110`.Message.Headers
        public var content: Content?
        public var trailers: IETF.RFC.`9110`.Message.Trailers

        public init(
            version: IETF.RFC.`9110`.Version = IETF.RFC.`9112`.Version.value,
            status: IETF.RFC.`9110`.Status,
            reason: IETF.RFC.`9110`.Status.Reason? = nil,
            headers: IETF.RFC.`9110`.Message.Headers = [],
            content: Content? = nil,
            trailers: IETF.RFC.`9110`.Message.Trailers = []
        ) {
            self.version = version
            self.status = status
            self.reason = reason
            self.headers = headers
            self.content = content
            self.trailers = trailers
        }
    }
}

extension IETF.RFC.`9112`.Message.Response: Equatable where Content: Equatable {}
extension IETF.RFC.`9112`.Message.Response: Hashable where Content: Hashable {}

extension IETF.RFC.`9112`.Message.Response {
    public init(
        _ response: IETF.RFC.`9110`.Message.Response<Content>,
        version: IETF.RFC.`9110`.Version = IETF.RFC.`9112`.Version.value
    ) {
        self.init(
            version: version,
            status: response.status,
            reason: response.reason,
            headers: response.headers,
            content: response.content,
            trailers: response.trailers
        )
    }

    public var semantic: IETF.RFC.`9110`.Message.Response<Content> {
        .init(
            status: status,
            reason: reason,
            headers: headers,
            content: content,
            trailers: trailers
        )
    }
}

extension IETF.RFC.`9112`.Message.Response: Swift.Sendable where Content: Swift.Sendable {}
