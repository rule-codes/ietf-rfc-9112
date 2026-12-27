#if Coder
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Frame {

        enum Phase {

            case head

            case body(Body)

            case end(IETF.RFC.`9110`.Message.Trailers)
        }
    }
#endif
