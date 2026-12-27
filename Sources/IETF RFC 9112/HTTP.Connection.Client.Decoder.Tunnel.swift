#if Coder
    extension IETF.RFC.`9112`.Connection.Client.Decoder {

        @usableFromInline
        enum Tunnel: Sendable {

            case opened

            case announced
        }
    }
#endif
