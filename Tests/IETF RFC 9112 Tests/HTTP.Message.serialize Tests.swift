#if Coder
    import Byte
    import IETF_RFC_3986
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Message.serialize Tests` {

        static func request(
            headers: IETF.RFC.`9110`.Message.Headers,
            content: [Byte]?
        ) throws -> IETF.RFC.`9112`.Message.Request<[Byte]> {
            IETF.RFC.`9112`.Message.Request(
                method: .post,
                target: .origin(path: try IETF.RFC.`3986`.URI.Path("/orders"), query: nil),
                headers: headers,
                content: content
            )
        }

        @Test
        func `a request is its head then its content`() throws {
            let request = try Self.request(
                headers: [
                    try IETF.RFC.`9110`.Field(name: "Host", value: "example.com"),
                    try IETF.RFC.`9110`.Field(name: "Content-Length", value: "5"),
                ],
                content: bytes("hello")
            )

            var buffer: [Byte] = []
            try request.serialize(into: &buffer)

            #expect(text(buffer) == "POST /orders HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\nhello")
        }

        @Test
        func `a serialized request parses back to the same head and content`() throws {
            let request = try Self.request(
                headers: [
                    try IETF.RFC.`9110`.Field(name: "Host", value: "example.com"),
                    try IETF.RFC.`9110`.Field(name: "Content-Length", value: "5"),
                ],
                content: bytes("hello")
            )
            var buffer: [Byte] = []
            try request.serialize(into: &buffer)

            var input = buffer[...]
            let head = try IETF.RFC.`9112`.Request.Head.coder.parse(&input)

            #expect(head == (try IETF.RFC.`9112`.Request.Head(request)))
            #expect(Array(input) == bytes("hello"))
        }

        @Test
        func `a request without framing fields has no body`() throws {
            let request = try Self.request(headers: [], content: bytes("hello"))

            var buffer: [Byte] = []
            try request.serialize(into: &buffer)

            #expect(text(buffer) == "POST /orders HTTP/1.1\r\n\r\n")
        }

        @Test
        func `a chunked request frames its content in chunks`() throws {
            let request = try Self.request(
                headers: [try IETF.RFC.`9110`.Field(name: "Transfer-Encoding", value: "chunked")],
                content: bytes("hello")
            )

            var buffer: [Byte] = []
            try request.serialize(into: &buffer)

            #expect(text(buffer) == "POST /orders HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n")
        }

        @Test
        func `a response is its head then its content until close`() throws {
            let response = IETF.RFC.`9112`.Message.Response<[Byte]>(
                status: .ok,
                reason: IETF.RFC.`9110`.Status.Reason(bytes("OK")),
                headers: [try IETF.RFC.`9110`.Field(name: "Content-Type", value: "text/plain")],
                content: bytes("hello")
            )

            var buffer: [Byte] = []
            try response.serialize(answering: .get, into: &buffer)

            #expect(text(buffer) == "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\n\r\nhello")
        }

        @Test
        func `a response to HEAD has no body`() throws {
            let response = IETF.RFC.`9112`.Message.Response<[Byte]>(status: .ok, content: bytes("hello"))

            var buffer: [Byte] = []
            try response.serialize(answering: .head, into: &buffer)

            #expect(text(buffer) == "HTTP/1.1 200 \r\n\r\n")
        }

        @Test
        func `conflicting content lengths are rejected`() throws {
            let response = IETF.RFC.`9112`.Message.Response<[Byte]>(
                status: .ok,
                headers: [try IETF.RFC.`9110`.Field(name: "Content-Length", value: "1, 2")]
            )

            var buffer: [Byte] = []
            #expect(throws: IETF.RFC.`9112`.Response.Head.Error.conflictingContentLength(["1", "2"])) {
                try response.serialize(answering: .get, into: &buffer)
            }
        }

        @Test
        func `a message without content is written as its head alone`() throws {
            var request: [Byte] = []
            try IETF.RFC.`9112`.Message.Request<[Byte]>(method: .get, target: .asterisk).serialize(into: &request)
            #expect(String(decoding: request.map(\.bitPattern), as: UTF8.self).hasSuffix("\r\n\r\n"))

            var response: [Byte] = []
            try IETF.RFC.`9112`.Message.Response<[Byte]>(status: .noContent).serialize(answering: .get, into: &response)
            let written = String(decoding: response.map(\.bitPattern), as: UTF8.self)
            #expect(written.hasPrefix("HTTP/1.1 204") && written.hasSuffix("\r\n\r\n"), "\(written)")
        }
    }
#endif
