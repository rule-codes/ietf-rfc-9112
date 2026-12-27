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

        @Test(arguments: [
            (" / HTTP/1.1", IETF.RFC.`9112`.Request.Line.Error.emptyMethod),
            ("GET", .expectedSpace),
            ("GET\r/ HTTP/1.1", .expectedSpace),
            ("GET  HTTP/1.1", .target(.empty)),
            ("CONNECT [::1 HTTP/1.1", .target(.authority)),
            ("GET / HTTP", .version(.format("HTTP"))),
            ("GET / HTTP/1/1", .version(.format("HTTP/1/1"))),
            ("GET / http/1.1", .version(.name("http"))),
            ("GET / HTTP/1", .version(.number("1"))),
            ("GET / HTTP/11.1", .version(.number("11.1"))),
            ("GET / HTTP/1.a", .version(.number("1.a"))),
            ("GET / HTTP/:.1", .version(.number(":.1"))),
            ("GET / HTTP/1.12", .version(.number("1.12"))),
            ("GET / HTTP/1,1", .version(.number("1,1"))),
        ])
        func `a line names the part that is at fault`(line: String, error: IETF.RFC.`9112`.Request.Line.Error) {
            var input = bytes(line)[...]
            #expect(throws: error) { try IETF.RFC.`9112`.Request.Line.coder.parse(&input) }
        }

        @Test(arguments: [IETF.RFC.`9112`.Request.Target.Policy.rejected, .encoded])
        func `a CONNECT line round trips under each policy`(policy: IETF.RFC.`9112`.Request.Target.Policy) throws {
            let source = "CONNECT example.org:443 HTTP/1.1"
            var input = bytes(source)[...]
            let line = try IETF.RFC.`9112`.Request.Line.Coder<ArraySlice<Byte>, [Byte]>(targets: policy).parse(&input)
            guard case .authority = line.target else {
                Issue.record("\(line.target) is not in authority form")
                return
            }
            #expect(line.received == nil)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Request.Line.coder.serialize(line, into: &buffer)
            #expect(text(buffer) == source)
        }

        @Test
        func `every version of two digits is read back as written`() throws {
            for major in UInt(0)...9 {
                for minor in UInt(0)...9 {
                    let version = try IETF.RFC.`9110`.Version(major: major, minor: minor)
                    var buffer: [Byte] = []
                    try IETF.RFC.`9112`.Version.coder.serialize(version, into: &buffer)
                    #expect(text(buffer) == "HTTP/\(major).\(minor)")
                    var input = buffer[...]
                    #expect(try IETF.RFC.`9112`.Version.coder.parse(&input) == version)
                }
            }
        }
    }
#endif
