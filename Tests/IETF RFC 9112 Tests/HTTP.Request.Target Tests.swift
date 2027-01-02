#if Coder
    import Byte
    import Coder
    import Cursor
    import IETF_RFC_3986
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Request.Target Tests` {

        @Test(arguments: ["/greeting?name=Ada", "http://example.org/greeting", "example.org:443", "*"])
        func `each form of target is read back from its semantic target`(line: String) throws {
            var input = bytes(line)[...]
            let target = try IETF.RFC.`9112`.Request.Target.coder.parse(&input)

            let restored = try IETF.RFC.`9112`.Request.Target(target.semantic)

            #expect(restored == target)
        }

        @Test(arguments: ["/greeting?name=Ada", "/greeting", "http://example.org/greeting", "*"])
        func `a target is written as it arrived`(line: String) throws {
            var input = bytes(line)[...]
            let target = try IETF.RFC.`9112`.Request.Target.coder.parse(&input)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Request.Target.coder.serialize(target, into: &buffer)

            #expect(text(buffer) == line)
        }

        @Test(arguments: [("/?a[]=1", "/?a%5B%5D=1"), ("/a|b", "/a%7Cb"), ("http://[::1]/{a}?b=^", "http://[::1]/%7Ba%7D?b=%5E")])
        func `a forbidden character is refused, or percent-encoded where the caller chooses it`(arrived: String, written: String) throws {
            var refused = bytes("GET \(arrived) HTTP/1.1")[...]
            #expect(throws: (any Swift::Error).self) { try IETF.RFC.`9112`.Request.Line.coder.parse(&refused) }

            var input = bytes("GET \(arrived) HTTP/1.1")[...]
            let line = try IETF.RFC.`9112`.Request.Line.Coder<ArraySlice<Byte>, [Byte]>(targets: .encoded).parse(&input)

            #expect(line.target.text == written)
            #expect(line.received == arrived)
        }

        @Test(arguments: ["/a#b", "/?a=100%", "/a\u{7F}", "/é"])
        func `what is neither is refused under each policy`(target: String) {
            var input = bytes("GET \(target) HTTP/1.1")[...]
            #expect(throws: (any Swift::Error).self) {
                try IETF.RFC.`9112`.Request.Line.Coder<ArraySlice<Byte>, [Byte]>(targets: .encoded).parse(&input)
            }
        }

        @Test(arguments: ["/a\r\nX-Other: marked", "/a\n", "/a\r", "/a b", "/a\tb", "/a\u{0}", "/a\u{7F}"])
        func `a target with a line break, white space or a control character is not written`(path: String) throws {
            let target = IETF.RFC.`9112`.Request.Target.absolute(IETF.RFC.`3986`.URI(unchecked: "http://example.org" + path))
            let line = IETF.RFC.`9112`.Request.Line(method: .get, target: target)
            var buffer: [Byte] = []

            #expect(throws: IETF.RFC.`9112`.Request.Target.Failure.forbidden) {
                try IETF.RFC.`9112`.Request.Target.coder.serialize(target, into: &buffer)
            }
            #expect(throws: IETF.RFC.`9112`.Request.Line.Error.target(.forbidden)) {
                try IETF.RFC.`9112`.Request.Line.coder.serialize(line, into: &buffer)
            }
            let head = try IETF.RFC.`9112`.Request.Head(line: line, framing: IETF.RFC.`9110`.Message.Headers([]))
            #expect(throws: IETF.RFC.`9112`.Request.Head.Error.line(.target(.forbidden))) {
                try IETF.RFC.`9112`.Request.Head.coder.serialize(head, into: &buffer)
            }
            #expect(buffer.isEmpty)
        }

        @Test
        func `an address in the query leaves a target in origin form`() throws {
            var input = bytes("GET /login?next=http://example.org/a HTTP/1.1")[...]

            let line = try IETF.RFC.`9112`.Request.Line.coder.parse(&input)

            guard case .origin = line.target else {
                Issue.record("\(line.target) is not in origin form")
                return
            }
            #expect(line.received == nil)
        }

        @Test
        func `a CONNECT target is read back from its semantic target`() throws {
            var input = bytes("example.org:443")[...]
            let target = try IETF.RFC.`9112`.Request.Target.Coder<ArraySlice<Byte>, [Byte]>(method: .connect).parse(&input)

            #expect(try IETF.RFC.`9112`.Request.Target(target.semantic) == target)
            #expect(target.text == "example.org:443")
        }

        @Test
        func `a relative reference is a target in origin form by its path, and none without one`() throws {
            let relative = try IETF.RFC.`9112`.Request.Target(.resource(IETF.RFC.`3986`.URI("/a?b=c")))
            #expect(relative.text == "/a?b=c")
            guard case .origin = relative else {
                Issue.record("\(relative) is not in origin form")
                return
            }
            #expect(throws: IETF.RFC.`9112`.Request.Target.Error.path) {
                try IETF.RFC.`9112`.Request.Target(.resource(IETF.RFC.`3986`.URI("?b=c")))
            }
        }

        @Test(arguments: ["*", "http://example.org", "http://example.org?a=b", "/a%20b"])
        func `a target without a forbidden character arrives as written where the caller encodes`(target: String) throws {
            var input = bytes(target)[...]
            let read = try IETF.RFC.`9112`.Request.Target.Coder<ArraySlice<Byte>, [Byte]>(policy: .encoded).parse(&input)
            #expect(read.text == target)
        }

        @Test(arguments: [
            "*", "/a?b=c", "http://example.org/a?b", "http://example.org?a=b", "HTTP://[::1]/{a}?b=^", "http://[::1]/a", "/a[]",
        ])
        func `a target read from text is the one the coder reads from its octets`(target: String) throws {
            var input = bytes(target)[...]
            let read = try IETF.RFC.`9112`.Request.Target.Coder<ArraySlice<Byte>, [Byte]>(policy: .encoded).parse(&input)
            #expect(try IETF.RFC.`9112`.Request.Target(target, policy: .encoded) == read)
        }

        @Test(arguments: ["", "/a b", "/a\n", "http://example.org/a b", "/é"])
        func `a text that is no target is refused`(target: String) {
            #expect(throws: IETF.RFC.`9112`.Request.Target.Failure.self) {
                try IETF.RFC.`9112`.Request.Target(target, policy: .encoded)
            }
        }

        @Test
        func `each forbidden character of a path or a query has its own percent-encoding`() throws {
            let written = ["\"": "%22", "<": "%3C", ">": "%3E", "[": "%5B", "\\": "%5C", "]": "%5D", "^": "%5E", "`": "%60", "{": "%7B", "|": "%7C", "}": "%7D"]
            for (character, code) in written {
                var input = bytes("/a\(character)?\(character)b")[...]
                let read = try IETF.RFC.`9112`.Request.Target.Coder<ArraySlice<Byte>, [Byte]>(policy: .encoded).parse(&input)
                #expect(read.text == "/a\(code)?\(code)b")
            }
        }
    }
#endif
