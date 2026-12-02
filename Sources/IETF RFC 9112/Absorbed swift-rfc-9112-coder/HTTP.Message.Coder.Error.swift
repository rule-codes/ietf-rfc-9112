#if Coder
    extension IETF.RFC.`9112`.Message.Coder {

        public enum Error: Swift::Error, Equatable {

            case bareCarriageReturn

            case headSectionTooLong(limit: Int)

            case bodyTooLong(limit: Int)

            case request(IETF.RFC.`9112`.Request.Head.Error)

            case response(IETF.RFC.`9112`.Response.Head.Error)

            case chunked(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error)
        }
    }
#endif
