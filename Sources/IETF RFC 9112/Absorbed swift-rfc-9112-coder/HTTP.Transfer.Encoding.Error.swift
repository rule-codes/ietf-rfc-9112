#if Coder
    extension IETF.RFC.`9112`.Transfer.Encoding {

        @frozen public enum Error: Swift::Error, Equatable {

            case empty

            case malformed
        }
    }
#endif
