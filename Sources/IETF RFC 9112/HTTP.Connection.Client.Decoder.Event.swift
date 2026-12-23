#if Coder
    public import Byte
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Connection.Client.Decoder {

        @frozen public enum Event: Equatable {

            case head(IETF.RFC.`9112`.Response.Head)

            case body([Byte])

            case end(IETF.RFC.`9110`.Message.Trailers)

            case tunnel
        }
    }

    extension IETF.RFC.`9112`.Connection.Client.Decoder.Event: Swift.Hashable {}
#endif
