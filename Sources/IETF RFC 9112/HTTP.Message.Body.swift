public import Byte
public import IETF_RFC_9110

extension IETF.RFC.`9112`.Message {

    @frozen public struct Body: Equatable {

        public let content: [Byte]

        public let trailers: IETF.RFC.`9110`.Message.Trailers

        public init(content: [Byte], trailers: IETF.RFC.`9110`.Message.Trailers = .init()) {
            self.content = content
            self.trailers = trailers
        }
    }
}

extension IETF.RFC.`9112`.Message.Body: Swift.Hashable {}
