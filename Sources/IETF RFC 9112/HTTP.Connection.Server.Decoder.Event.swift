#if Coder
    public import Byte
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Connection.Server.Decoder {

        @frozen public enum Event: Equatable {

            case head(IETF.RFC.`9112`.Request.Head)

            case body([Byte])

            case end(IETF.RFC.`9110`.Message.Trailers)
        }
    }

    extension IETF.RFC.`9112`.Connection.Server.Decoder.Event: Swift.Hashable {}
#endif
