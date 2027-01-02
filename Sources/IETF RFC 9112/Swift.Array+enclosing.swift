#if Coder
    public import Byte
    import Cardinal
    public import IETF_RFC_9110

    extension [Byte] {

        public init(enclosing message: IETF.RFC.`9110`.Message.Request<[Byte]>) throws(IETF.RFC.`9112`.Message.Error) {
            var message = message
            let content = message.content ?? []
            if !content.isEmpty, message.headers[.contentLength].isEmpty, message.headers[.transferEncoding].isEmpty {
                message.headers.append(.init(name: .contentLength, value: .init(unchecked: "\(content.count)")))
            }
            self = []
            let length: IETF.RFC.`9112`.Message.Body.Length
            do throws(IETF.RFC.`9112`.Request.Head.Error) {
                let head = try IETF.RFC.`9112`.Request.Head(message)
                try IETF.RFC.`9112`.Request.Head.coder.serialize(head, into: &self)
                length = head.length
            } catch {
                throw .request(error)
            }
            try append(content, trailers: message.trailers, framed: length)
        }

        public init(
            enclosing message: IETF.RFC.`9110`.Message.Response<[Byte]>,
            answering method: IETF.RFC.`9110`.Method
        ) throws(IETF.RFC.`9112`.Message.Error) {
            self = []
            let length: IETF.RFC.`9112`.Message.Body.Length
            do throws(IETF.RFC.`9112`.Response.Head.Error) {
                let head = try IETF.RFC.`9112`.Response.Head(message, answering: method)
                try IETF.RFC.`9112`.Response.Head.Coder<ArraySlice<Byte>, [Byte]>(answering: method).serialize(head, into: &self)
                length = head.length
            } catch {
                throw .response(error)
            }
            try append(message.content ?? [], trailers: message.trailers, framed: length)
        }

        private mutating func append(
            _ content: [Byte],
            trailers: IETF.RFC.`9110`.Message.Trailers,
            framed length: IETF.RFC.`9112`.Message.Body.Length
        ) throws(IETF.RFC.`9112`.Message.Error) {
            if length == .chunked {
                do throws(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error) {
                    try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.serialize(chunk: content, into: &self)
                    try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.serialize(last: trailers, into: &self)
                } catch {
                    throw .chunked(error)
                }
                return
            }
            guard trailers.isEmpty, length == .untilClose || length.fixed == Cardinal(counting: content) else { throw .cut }
            self += content
        }
    }
#endif
