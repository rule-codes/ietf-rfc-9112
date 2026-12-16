#if Coder
    import Byte
    import Cardinal
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Frame {

        enum Phase {

            case head

            case length(Int)

            case chunkLine

            case chunkData(Int)

            case chunkEnd

            case trailers

            case untilClose

            case end(IETF.RFC.`9110`.Message.Trailers)

            case tunnel

            case tunnelled
        }
    }
#endif
