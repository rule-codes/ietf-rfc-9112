extension IETF.RFC.`9112`.Connection.Client {

    @frozen public enum State: Equatable {

        case head

        case body(IETF.RFC.`9112`.Message.Body.Length)

        case tunnelled

        case finished
    }
}

extension IETF.RFC.`9112`.Connection.Client.State: Swift.Hashable {}
