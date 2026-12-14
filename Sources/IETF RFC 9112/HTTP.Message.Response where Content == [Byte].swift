#if Coder
    public import Byte
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Response where Content == [Byte] {

        public func serialize<Buffer: RangeReplaceableCollection<Byte>>(
            answering method: IETF.RFC.`9110`.Method,
            into buffer: inout Buffer
        ) throws(IETF.RFC.`9112`.Response.Head.Error) {
            let head = try IETF.RFC.`9112`.Response.Head(self, answering: method)
            try IETF.RFC.`9112`.Response.Head.Coder<ArraySlice<Byte>, Buffer>().serialize(head, into: &buffer)
            do throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
                try IETF.RFC.`9112`.Message.Body(content: content ?? [], trailers: trailers)
                    .serialize(framed: head.length, into: &buffer)
            } catch {
                throw .transferEncoding("chunked")
            }
        }
    }
#endif
