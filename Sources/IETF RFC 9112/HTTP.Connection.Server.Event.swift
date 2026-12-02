extension IETF.RFC.`9112`.Connection.Server {

    public enum Event: Equatable {

        case head(IETF.RFC.`9112`.Request.Head, connection: IETF.RFC.`9112`.Connection?)

        case end

        case close
    }
}
