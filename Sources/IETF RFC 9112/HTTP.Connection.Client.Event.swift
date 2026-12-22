extension IETF.RFC.`9112`.Connection.Client {

    @frozen public enum Event: Equatable {

        case head(IETF.RFC.`9112`.Response.Head, connection: IETF.RFC.`9112`.Connection?)

        case end

        case close
    }
}

extension IETF.RFC.`9112`.Connection.Client.Event: Swift.Hashable {}
