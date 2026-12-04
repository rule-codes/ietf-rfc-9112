#if Coder
    extension IETF.RFC.`9112`.Connection.Server.Coder {

        public enum Error: Swift::Error, Equatable {

            case message(IETF.RFC.`9112`.Message.Coder.Error)

            case connection(IETF.RFC.`9112`.Connection.Server.Error)
        }
    }
#endif
