#if Coder
    extension Framing {

        enum Error: Swift::Error, Equatable {

            case transferEncoding(String)

            case contentLength(String)

            case conflictingContentLength([String])
        }
    }
#endif
