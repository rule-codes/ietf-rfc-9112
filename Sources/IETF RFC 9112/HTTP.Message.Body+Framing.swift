#if Coder
    public import Byte
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Body {

        public func serialize<Buffer: RangeReplaceableCollection<Byte>>(
            framed length: IETF.RFC.`9112`.Message.Body.Length,
            into buffer: inout Buffer
        ) throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
            switch length {
            case .chunked:
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder<ArraySlice<Byte>, Buffer>()
                    .serialize(
                        IETF.RFC.`9112`.Transfer.Coding.Chunked.Result(
                            data: content,
                            extensions: [],
                            trailers: Array(trailers)
                        ),
                        into: &buffer
                    )

            case .none:
                return

            case .length, .untilClose, .tunnel:
                buffer.append(contentsOf: content)
            }
        }
    }
#endif
