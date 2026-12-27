#if Coder
    extension IETF.RFC.`9112`.Message.Frame {

        enum Body {

            case length(Int)

            case chunkLine

            case chunkData(Int)

            case chunkEnd

            case trailers

            case untilClose
        }
    }
#endif
