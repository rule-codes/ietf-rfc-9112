#if Coder
    import Byte
    import Cardinal
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Frame {

        enum Step {

            case body([Byte], consumed: Int)

            case end(IETF.RFC.`9110`.Message.Trailers, consumed: Int)

            case framing(consumed: Int)
        }
    }
#endif
