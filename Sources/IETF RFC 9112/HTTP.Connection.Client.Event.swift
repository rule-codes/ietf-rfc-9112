extension IETF.RFC.`9112`.Connection.Client {

    public enum Event: Equatable {

        case head(IETF.RFC.`9112`.Response.Head, connection: IETF.RFC.`9112`.Connection?)

        case end

        case close
    }
}
