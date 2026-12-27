#if Coder
    import Cardinal

    extension IETF.RFC.`9112`.Message.Frame {

        enum Body {

            case length(Cardinal)

            case chunkLine

            case chunkData(Cardinal)

            case chunkEnd

            case trailers

            case untilClose
        }
    }
#endif
