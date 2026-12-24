#if Coder
    import Byte
    import Coder
    import Cursor
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Request.Line.Coder Tests` {

        @Test
        func `a request line reads as its method target and version`() throws {
            var input = bytes("GET /greeting?name=Ada HTTP/1.1")[...]

            let line = try IETF.RFC.`9112`.Request.Line.coder.parse(&input)

            #expect(line.method == .get)
            #expect(line.version == IETF.RFC.`9112`.Version.value)
        }

        @Test
        func `a method that is no token is refused`() {
            var input = bytes("G(T / HTTP/1.1")[...]

            #expect(throws: IETF.RFC.`9112`.Request.Line.Error.invalidMethod("G(T")) {
                try IETF.RFC.`9112`.Request.Line.coder.parse(&input)
            }
        }

        @Test
        func `a request line round trips`() throws {
            var input = bytes("POST /orders HTTP/1.1")[...]
            let line = try IETF.RFC.`9112`.Request.Line.coder.parse(&input)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Request.Line.coder.serialize(line, into: &buffer)

            #expect(text(buffer) == "POST /orders HTTP/1.1")
        }

        @Test
        func `an asterisk target round trips`() throws {
            var input = bytes("OPTIONS * HTTP/1.1")[...]
            let line = try IETF.RFC.`9112`.Request.Line.coder.parse(&input)

            #expect(line.target == .asterisk)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Request.Line.coder.serialize(line, into: &buffer)
            #expect(text(buffer) == "OPTIONS * HTTP/1.1")
        }

        @Test
        func `a line without a version is rejected`() {
            var input = bytes("GET /")[...]

            #expect(throws: (any Swift::Error).self) {
                try IETF.RFC.`9112`.Request.Line.coder.parse(&input)
            }
        }

        @Test
        func `a version and a target are read by their shared coders`() throws {
            var version = ArraySlice([Byte](utf8: "HTTP/1.1 rest"))
            let read = try IETF.RFC.`9112`.Version.coder.parse(&version)
            #expect(read == IETF.RFC.`9112`.Version.value)
            var target = ArraySlice([Byte](utf8: "* rest"))
            let asterisk = try IETF.RFC.`9112`.Request.Target.coder.parse(&target)
            #expect(asterisk == .asterisk)
        }

        @Test(arguments: [":443", "example.org:65536"])
        func `a CONNECT target with an empty host or a port that Port cannot hold is rejected`(target: String) {
            var input = bytes("CONNECT \(target) HTTP/1.1")[...]

            #expect(throws: (any Swift::Error).self) {
                try IETF.RFC.`9112`.Request.Line.coder.parse(&input)
            }
        }
    }
#endif
