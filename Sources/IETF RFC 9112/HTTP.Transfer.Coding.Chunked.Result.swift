public import Byte
public import IETF_RFC_9110

extension IETF.RFC.`9112`.Transfer.Coding.Chunked {

    @frozen public struct Result: Equatable {
        public let data: [Byte]
        public let extensions: [[Extension]]
        public let trailers: [IETF.RFC.`9110`.Field]

        public init(
            data: [Byte],
            extensions: [[Extension]],
            trailers: [IETF.RFC.`9110`.Field]
        ) {
            self.data = data
            self.extensions = extensions
            self.trailers = trailers
        }
    }
}

extension IETF.RFC.`9112`.Transfer.Coding.Chunked.Result: Swift.Hashable {}
