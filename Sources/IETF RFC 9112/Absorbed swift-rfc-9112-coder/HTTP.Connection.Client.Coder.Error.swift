#if Coder
    extension IETF.RFC.`9112`.Connection.Client.Coder {

        @frozen public enum Error: Swift::Error, Equatable {

            case message(IETF.RFC.`9112`.Message.Coder.Error)

            case connection(IETF.RFC.`9112`.Connection.Client.Error)
        }
    }

    extension IETF.RFC.`9112`.Connection.Client.Coder.Error: Swift.Hashable {}
#endif
