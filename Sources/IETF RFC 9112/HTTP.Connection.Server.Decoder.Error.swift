#if Coder
    extension IETF.RFC.`9112`.Connection.Server.Decoder {

        @frozen public enum Error: Swift::Error, Equatable {

            case message(IETF.RFC.`9112`.Message.Error)

            case connection(IETF.RFC.`9112`.Connection.Server.Error)
        }
    }

    extension IETF.RFC.`9112`.Connection.Server.Decoder.Error: Swift.Hashable {}
#endif
