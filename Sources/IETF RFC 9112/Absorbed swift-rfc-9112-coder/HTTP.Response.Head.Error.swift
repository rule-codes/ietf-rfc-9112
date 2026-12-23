#if Coder
    extension IETF.RFC.`9112`.Response.Head {

        @frozen public enum Error: Swift::Error, Equatable {

            case line(IETF.RFC.`9112`.Response.Line.Error)

            case expectedTerminator

            case field(IETF.RFC.`9112`.Field.Error)

            case transferEncoding(String)

            case contentLength(String)

            case conflictingContentLength([String])

            case length(IETF.RFC.`9112`.Message.Body.Length.Error)
        }
    }

    extension IETF.RFC.`9112`.Response.Head.Error: Swift.Hashable {}
#endif
