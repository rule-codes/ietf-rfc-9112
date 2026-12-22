public import IETF_RFC_9110

extension IETF.RFC.`9112`.Response {
    @frozen public struct Line: Equatable {
        public let version: IETF.RFC.`9110`.Version
        public let status: IETF.RFC.`9110`.Status
        public let reason: IETF.RFC.`9110`.Status.Reason?

        public init(
            version: IETF.RFC.`9110`.Version = IETF.RFC.`9112`.Version.value,
            status: IETF.RFC.`9110`.Status,
            reason: IETF.RFC.`9110`.Status.Reason? = nil
        ) {
            self.version = version
            self.status = status
            self.reason = reason
        }
    }
}

extension IETF.RFC.`9112`.Response.Line: Swift.Hashable {}
