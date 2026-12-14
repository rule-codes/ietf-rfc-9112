#if Coder
    public import Byte
    import IETF_RFC_9110

    extension IETF.RFC.`9112`.Message.Request where Content == [Byte] {

        public func serialize<Buffer: RangeReplaceableCollection<Byte>>(
            into buffer: inout Buffer
        ) throws(IETF.RFC.`9112`.Request.Head.Error) {
            let head = try IETF.RFC.`9112`.Request.Head(self)
            try IETF.RFC.`9112`.Request.Head.Coder<ArraySlice<Byte>, Buffer>().serialize(head, into: &buffer)
            do throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
                try IETF.RFC.`9112`.Message.Body(content: content ?? [], trailers: trailers)
                    .serialize(framed: head.length, into: &buffer)
            } catch {
                throw .transferEncoding("chunked")
            }
        }
    }
#endif
