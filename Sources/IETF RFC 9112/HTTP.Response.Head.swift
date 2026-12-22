public import IETF_RFC_9110

extension IETF.RFC.`9112`.Response {

    @frozen public struct Head: Equatable {

        public let line: IETF.RFC.`9112`.Response.Line

        public let headers: IETF.RFC.`9110`.Message.Headers

        public let length: IETF.RFC.`9112`.Message.Body.Length

        public init(
            line: IETF.RFC.`9112`.Response.Line,
            headers: IETF.RFC.`9110`.Message.Headers = [],
            length: IETF.RFC.`9112`.Message.Body.Length = .none
        ) {
            self.line = line
            self.headers = headers
            self.length = length
        }
    }
}

extension IETF.RFC.`9112`.Response.Head: Swift.Hashable {}
