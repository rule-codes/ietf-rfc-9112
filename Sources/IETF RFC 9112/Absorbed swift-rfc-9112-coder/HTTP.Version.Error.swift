#if Coder
    extension IETF.RFC.`9112`.Version {

        @frozen public enum Error: Swift::Error, Equatable {

            case format(String)

            case name(String)

            case number(String)
        }
    }

    extension IETF.RFC.`9112`.Version.Error: Swift.Hashable {}
#endif
