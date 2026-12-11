extension IETF.RFC.`9112`.Connection.Server {

    @frozen public enum Error: Swift::Error, Equatable {

        case closeDelimitedRequest

        case unexpectedHead

        case unexpectedEnd
    }
}
