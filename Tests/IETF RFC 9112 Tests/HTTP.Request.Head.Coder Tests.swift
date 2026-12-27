#if Coder
    import Byte
    import Coder
    import Cursor
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Request.Head.Coder Tests` {

        @Test
        func `a request head reads its line fields and body length`() throws {
            var input = bytes(
                "POST /orders HTTP/1.1\r\nHost: example.com\r\nContent-Length: 5\r\n\r\n"
            )[...]

            let head = try IETF.RFC.`9112`.Request.Head.coder.parse(&input)

            #expect(head.line.method == .post)
            #expect(head.headers.count == 2)
            #expect(head.length == .length(5))
        }

        @Test
        func `a request head round trips`() throws {
            let source = "GET / HTTP/1.1\r\nHost: example.com\r\n\r\n"
            var input = bytes(source)[...]
            let head = try IETF.RFC.`9112`.Request.Head.coder.parse(&input)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Request.Head.coder.serialize(head, into: &buffer)

            #expect(text(buffer) == source)
        }

        @Test
        func `a chunked request head frames a chunked body`() throws {
            var input = bytes(
                "POST / HTTP/1.1\r\nHost: example.com\r\nTransfer-Encoding: chunked\r\n\r\n"
            )[...]

            #expect(try IETF.RFC.`9112`.Request.Head.coder.parse(&input).length == .chunked)
        }

        @Test(arguments: [
            "GET / HTTP/1.1\rHost: a\r\n\r\n",
            "GET / HTTP/1.1\r\nHost: a\r\r\n",
            "GET / HTTP/1.1\r\nHost: a\r\n\r",
        ])
        func `a bare carriage return ends no line of a head`(head: String) {
            var input = bytes(head)[...]

            #expect(throws: IETF.RFC.`9112`.Request.Head.Error.self) {
                try IETF.RFC.`9112`.Request.Head.coder.parse(&input)
            }
        }

        @Test(arguments: ["chunked identity", "chunked;a=b", "chunked\u{B}, identity", "chunked, x/y"])
        func `a transfer coding list that is not tokens between commas is refused`(value: String) {
            var input = bytes("POST / HTTP/1.1\r\nTransfer-Encoding: \(value)\r\n\r\n")[...]

            #expect(throws: IETF.RFC.`9112`.Request.Head.Error.transferEncoding(value)) {
                try IETF.RFC.`9112`.Request.Head.coder.parse(&input)
            }
        }

        @Test
        func `an HTTP 1.0 request with a transfer coding has faulty framing`() {
            var input = bytes("POST / HTTP/1.0\r\nTransfer-Encoding: chunked\r\n\r\n")[...]

            #expect(throws: IETF.RFC.`9112`.Request.Head.Error.length(.transferEncodingBeforeChunkedVersion)) {
                try IETF.RFC.`9112`.Request.Head.coder.parse(&input)
            }
        }

        @Test
        func `conflicting content lengths are rejected`() {
            var input = bytes("POST / HTTP/1.1\r\nContent-Length: 1, 2\r\n\r\n")[...]

            #expect(throws: IETF.RFC.`9112`.Request.Head.Error.conflictingContentLength(["1", "2"])) {
                try IETF.RFC.`9112`.Request.Head.coder.parse(&input)
            }
        }

        @Test(arguments: [
            ("G(T / HTTP/1.1\r\n\r\n", IETF.RFC.`9112`.Request.Head.Error.line(.invalidMethod("G(T"))),
            ("GET / HTTP/1.1", .expectedTerminator),
            ("GET / HTTP/1.1\r\nHost: a", .expectedTerminator),
            ("GET / HTTP/1.1\r\nHost\r\n\r\n", .field(.missingColon)),
            ("POST / HTTP/1.1\r\nContent-Length: x\r\n\r\n", .contentLength("x")),
            ("POST / HTTP/1.1\r\nTransfer-Encoding: ,\r\n\r\n", .transferEncoding(",")),
            ("POST / HTTP/1.1\r\nTransfer-Encoding: chunked\r\nContent-Length: 1\r\n\r\n", .length(.transferEncodingWithContentLength)),
        ])
        func `a head names the part that is at fault`(head: String, error: IETF.RFC.`9112`.Request.Head.Error) {
            var input = bytes(head)[...]
            #expect(throws: error) { try IETF.RFC.`9112`.Request.Head.coder.parse(&input) }
        }

        @Test
        func `a head with a field that would end its line is not written`() {
            let field = IETF.RFC.`9110`.Field(name: .host, value: IETF.RFC.`9110`.Field.Value(unchecked: "a\r\nb"))
            var buffer: [Byte] = []
            #expect(throws: IETF.RFC.`9112`.Request.Head.Error.field(.value("a\r\nb"))) {
                try IETF.RFC.`9112`.Request.Head.coder.serialize(.init(line: .init(method: .get, target: .asterisk), headers: [field]), into: &buffer)
            }
        }
    }

    @Suite
    struct `HTTP.Response.Head.Coder Tests` {

        @Test
        func `a response head reads its line fields and body length`() throws {
            var input = bytes("HTTP/1.1 200 OK\r\nContent-Length: 3\r\n\r\n")[...]

            let head = try IETF.RFC.`9112`.Response.Head.coder.parse(&input)

            #expect(head.line.status == IETF.RFC.`9110`.Status(200))
            #expect(head.length == .length(3))
        }

        @Test
        func `a response to head carries no body`() throws {
            var input = bytes("HTTP/1.1 200 OK\r\nContent-Length: 3\r\n\r\n")[...]

            let coder = IETF.RFC.`9112`.Response.Head.Coder<ArraySlice<Byte>, [Byte]>(answering: .head)

            #expect(try coder.parse(&input).length == .none)
        }

        @Test
        func `a response head round trips`() throws {
            let source = "HTTP/1.1 204 No Content\r\n\r\n"
            var input = bytes(source)[...]
            let head = try IETF.RFC.`9112`.Response.Head.coder.parse(&input)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Response.Head.coder.serialize(head, into: &buffer)

            #expect(text(buffer) == source)
        }

        @Test(arguments: [
            ("HTTP/1 200 OK\r\n\r\n", IETF.RFC.`9112`.Response.Head.Error.line(.version(.number("1")))),
            ("HTTP/1.1 200 OK\rA: b\r\n\r\n", .expectedTerminator),
            ("HTTP/1.1 200 OK\r\nA: b\r\r\n", .expectedTerminator),
            ("HTTP/1.1 200 OK\r\nHost\r\n\r\n", .field(.missingColon)),
            ("HTTP/1.1 200 OK\r\nContent-Length: x\r\n\r\n", .contentLength("x")),
            ("HTTP/1.1 200 OK\r\nTransfer-Encoding: a b\r\n\r\n", .transferEncoding("a b")),
            ("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nContent-Length: 1\r\n\r\n", .length(.transferEncodingWithContentLength)),
        ])
        func `a head names the part that is at fault`(head: String, error: IETF.RFC.`9112`.Response.Head.Error) {
            var input = bytes(head)[...]
            #expect(throws: error) { try IETF.RFC.`9112`.Response.Head.coder.parse(&input) }
        }

        @Test
        func `a head with fields round trips`() throws {
            let source = "HTTP/1.1 200 OK\r\nContent-Length: 3\r\nA: b\r\n\r\n"
            var input = bytes(source)[...]
            let head = try IETF.RFC.`9112`.Response.Head.coder.parse(&input)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Response.Head.coder.serialize(head, into: &buffer)

            #expect(text(buffer) == source)
        }

        @Test
        func `a head with a reason or a field that would end its line is not written`() {
            let reason = IETF.RFC.`9110`.Status.Reason(bytes("a\r\nb"))
            let field = IETF.RFC.`9110`.Field(name: .host, value: IETF.RFC.`9110`.Field.Value(unchecked: "a\r\nb"))
            var buffer: [Byte] = []
            #expect(throws: IETF.RFC.`9112`.Response.Head.Error.line(.reason(reason))) {
                try IETF.RFC.`9112`.Response.Head.coder.serialize(.init(line: .init(status: .ok, reason: reason)), into: &buffer)
            }
            #expect(throws: IETF.RFC.`9112`.Response.Head.Error.field(.value("a\r\nb"))) {
                try IETF.RFC.`9112`.Response.Head.coder.serialize(.init(line: .init(status: .ok), headers: [field]), into: &buffer)
            }
        }
    }
#endif
