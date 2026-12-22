public import IETF_RFC_9110

extension IETF.RFC.`9112`.Request {
    @frozen public struct Line: Equatable {
        public let method: IETF.RFC.`9110`.Method
        public let target: IETF.RFC.`9112`.Request.Target
        public let version: IETF.RFC.`9110`.Version

        public init(
            method: IETF.RFC.`9110`.Method,
            target: IETF.RFC.`9112`.Request.Target,
            version: IETF.RFC.`9110`.Version = IETF.RFC.`9112`.Version.value
        ) {
            self.method = method
            self.target = target
            self.version = version
        }
    }
}

extension IETF.RFC.`9112`.Request.Line: Swift.Hashable {}
