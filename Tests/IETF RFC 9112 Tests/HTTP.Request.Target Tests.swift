#if Coder
    import Byte
    import Coder
    import Cursor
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
    }
#endif
