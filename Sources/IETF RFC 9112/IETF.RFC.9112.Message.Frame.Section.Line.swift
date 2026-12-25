#if Coder
    import Byte
    import Cardinal
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Frame.Section {

        enum Line {

            case start

            case name

            case blank

            case value(from: Int)
        }
    }
#endif
