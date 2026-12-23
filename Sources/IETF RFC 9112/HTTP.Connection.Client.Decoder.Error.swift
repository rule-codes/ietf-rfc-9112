#if Coder
    extension IETF.RFC.`9112`.Connection.Client.Decoder {

        @frozen public enum Error: Swift::Error, Equatable {

            case message(IETF.RFC.`9112`.Message.Error)

            case connection(IETF.RFC.`9112`.Connection.Client.Error)
        }
    }

    extension IETF.RFC.`9112`.Connection.Client.Decoder.Error: Swift.Hashable {}
#endif
