#if Coder
    import Byte
    import Coder
    import Cursor
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Response.Line.Coder Tests` {

        @Test
        func `a status line reads as its version status and reason`() throws {
            var input = bytes("HTTP/1.1 200 OK")[...]

            let line = try IETF.RFC.`9112`.Response.Line.coder.parse(&input)

            #expect(line.status == IETF.RFC.`9110`.Status(200))
            #expect(line.reason == IETF.RFC.`9110`.Status.Reason(bytes("OK")))
        }

        @Test
        func `a status line round trips`() throws {
            var input = bytes("HTTP/1.1 404 Not Found")[...]
            let line = try IETF.RFC.`9112`.Response.Line.coder.parse(&input)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Response.Line.coder.serialize(line, into: &buffer)

            #expect(text(buffer) == "HTTP/1.1 404 Not Found")
        }

        @Test
        func `a status line without a reason keeps the space before its empty reason`() throws {
            var input = bytes("HTTP/1.1 204")[...]
            let line = try IETF.RFC.`9112`.Response.Line.coder.parse(&input)

            #expect(line.reason == nil)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Response.Line.coder.serialize(line, into: &buffer)
            #expect(text(buffer) == "HTTP/1.1 204 ")
        }

        @Test
        func `a status outside the range is rejected`() {
            var input = bytes("HTTP/1.1 999 Nope")[...]

            #expect(throws: IETF.RFC.`9112`.Response.Line.Error.statusOutOfRange(999)) {
                try IETF.RFC.`9112`.Response.Line.coder.parse(&input)
            }
        }

        @Test(arguments: ["kept\r\nX-Other: marked", "kept\nmarked", "kept\rmarked", "kept\u{0}marked"])
        func `a reason phrase with CR, LF or NUL is not written`(_ text: String) {
            let reason = IETF.RFC.`9110`.Status.Reason(bytes(text))
            var buffer: [Byte] = []

            #expect(throws: IETF.RFC.`9112`.Response.Line.Error.reason(reason)) {
                try IETF.RFC.`9112`.Response.Line.coder.serialize(.init(status: .ok, reason: reason), into: &buffer)
            }
            #expect(buffer.isEmpty)
        }

        @Test(arguments: [
            ("HTTP/1 200 OK", IETF.RFC.`9112`.Response.Line.Error.version(.number("1"))),
            ("HTTP/1.1", .expectedSpace),
            ("HTTP/1.1 20 OK", .status("20")),
            ("HTTP/1.1 2x0 OK", .status("2x0")),
            ("HTTP/1.1 099 OK", .statusOutOfRange(99)),
            ("HTTP/1.1 600 OK", .statusOutOfRange(600)),
        ])
        func `a line names the part that is at fault`(line: String, error: IETF.RFC.`9112`.Response.Line.Error) {
            var input = bytes(line)[...]
            #expect(throws: error) { try IETF.RFC.`9112`.Response.Line.coder.parse(&input) }
        }

        @Test
        func `a line without a space after its status ends there`() throws {
            var input = bytes("HTTP/1.1 204\r\nA: b")[...]
            #expect(try IETF.RFC.`9112`.Response.Line.coder.parse(&input).reason == nil)
            #expect(text(Array(input)) == "\r\nA: b")
        }

        @Test
        func `an empty reason after its space is none`() throws {
            var input = bytes("HTTP/1.1 599 ")[...]
            let line = try IETF.RFC.`9112`.Response.Line.coder.parse(&input)
            #expect(line.status == IETF.RFC.`9110`.Status(599))
            #expect(line.reason == nil)
        }
    }
#endif
