#if Coder
    extension IETF.RFC.`9112`.Request.Line {

        @frozen public enum Error: Swift::Error, Equatable {

            case emptyMethod
            case invalidMethod(String)

            case expectedSpace

            case target(IETF.RFC.`9112`.Request.Target.Failure)

            case version(IETF.RFC.`9112`.Version.Error)
        }
    }

    extension IETF.RFC.`9112`.Request.Line.Error: Swift.Hashable {}
#endif
