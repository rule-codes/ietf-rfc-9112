#if Coder
    extension IETF.RFC.`9112`.Host {

        @frozen public enum Failure: Swift::Error, Equatable {

            case empty

            case whitespace(String)

            case unclosedBracket(String)

            case invalidPort(String)

            case missing

            case duplicated(count: Int)

            case mismatch(IETF.RFC.`9112`.Host, authority: IETF.RFC.`9112`.Host?)
        }
    }

    extension IETF.RFC.`9112`.Host.Failure: Swift.Hashable {}
#endif
