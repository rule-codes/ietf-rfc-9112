extension IETF.RFC.`9112`.Connection.Server {

    @frozen public enum State: Equatable {

        case head

        case body(IETF.RFC.`9112`.Message.Body.Length)

        case finished
    }
}
