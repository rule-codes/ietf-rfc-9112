#if Coder
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Response.Line {

        @frozen public enum Error: Swift::Error, Equatable {

            case version(IETF.RFC.`9112`.Version.Error)

            case expectedSpace

            case status(String)

            case statusOutOfRange(Int)

            case reason(IETF.RFC.`9110`.Status.Reason)
        }
    }

    extension IETF.RFC.`9112`.Response.Line.Error: Swift.Hashable {}
#endif
