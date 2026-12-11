#if Coder
    extension IETF.RFC.`9112`.Message.Coder {

        @frozen public enum Terminal: Equatable, Hashable {

            case clean

            case truncated(unconsumed: Int)
        }
    }
#endif
