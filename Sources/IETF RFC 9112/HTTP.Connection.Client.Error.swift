extension IETF.RFC.`9112`.Connection.Client {

    @frozen public enum Error: Swift::Error, Equatable {

        case responseWithoutRequest

        case unexpectedHead

        case unexpectedEnd
    }
}
