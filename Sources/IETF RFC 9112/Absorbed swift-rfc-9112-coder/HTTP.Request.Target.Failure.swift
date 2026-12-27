#if Coder
    extension IETF.RFC.`9112`.Request.Target {

        @frozen public enum Failure: Swift::Error, Equatable {

            case empty

            case absolute

            case authority

            case path

            case query

            case forbidden
        }
    }
#endif
