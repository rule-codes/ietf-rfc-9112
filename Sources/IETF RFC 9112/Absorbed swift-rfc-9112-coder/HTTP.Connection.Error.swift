#if Coder
    extension IETF.RFC.`9112`.Connection {

        @frozen public enum Error: Swift::Error, Equatable {

            case empty

            case malformed
        }
    }
#endif
