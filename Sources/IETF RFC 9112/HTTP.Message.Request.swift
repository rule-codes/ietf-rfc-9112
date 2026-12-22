public import IETF_RFC_9110

extension IETF.RFC.`9112`.Message {
    @frozen public struct Request<Content> {
        public var version: IETF.RFC.`9110`.Version
        public var method: IETF.RFC.`9110`.Method
        public var target: IETF.RFC.`9112`.Request.Target
        public var headers: IETF.RFC.`9110`.Message.Headers
        public var content: Content?
        public var trailers: IETF.RFC.`9110`.Message.Trailers

        public init(
            version: IETF.RFC.`9110`.Version = IETF.RFC.`9112`.Version.value,
            method: IETF.RFC.`9110`.Method,
            target: IETF.RFC.`9112`.Request.Target,
            headers: IETF.RFC.`9110`.Message.Headers = [],
            content: Content? = nil,
            trailers: IETF.RFC.`9110`.Message.Trailers = []
        ) {
            self.version = version
            self.method = method
            self.target = target
            self.headers = headers
            self.content = content
            self.trailers = trailers
        }
    }
}

extension IETF.RFC.`9112`.Message.Request: Equatable where Content: Equatable {}
extension IETF.RFC.`9112`.Message.Request: Hashable where Content: Hashable {}

extension IETF.RFC.`9112`.Message.Request {
    public init(
        _ request: IETF.RFC.`9110`.Message.Request<Content>,
        version: IETF.RFC.`9110`.Version = IETF.RFC.`9112`.Version.value
    ) throws(IETF.RFC.`9112`.Request.Target.Error) {
        self.init(
            version: version,
            method: request.method,
            target: try IETF.RFC.`9112`.Request.Target(request.target),
            headers: request.headers,
            content: request.content,
            trailers: request.trailers
        )
    }

    public var semantic: IETF.RFC.`9110`.Message.Request<Content> {
        .init(
            method: method,
            target: target.semantic,
            headers: headers,
            content: content,
            trailers: trailers
        )
    }
}

extension IETF.RFC.`9112`.Message.Request: Swift.Sendable where Content: Swift.Sendable {}
