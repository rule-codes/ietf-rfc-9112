#if Coder
    import Byte
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Request.Head+Message Tests` {

        @Test
        func `a request head is written from a request in HTTP 1 1 with its framing`() throws {
            let request = IETF.RFC.`9110`.Message.Request<[Byte]>(
                method: .post,
                target: .asterisk,
                headers: [try IETF.RFC.`9110`.Field(name: "Content-Length", value: "5")]
            )

            let head = try IETF.RFC.`9112`.Request.Head(request)

            #expect(head.line.version == IETF.RFC.`9112`.Version.value)
            #expect(head.line.target == .asterisk)
            #expect(head.length == .length(5))
        }

        @Test
        func `a request whose target has no path has no head`() {
            let request = IETF.RFC.`9110`.Message.Request<[Byte]>(method: .get, target: .init(unchecked: "?a=b"))

            #expect(throws: IETF.RFC.`9112`.Request.Head.Error.line(.target(.path))) {
                try IETF.RFC.`9112`.Request.Head(request)
            }
        }
    }
#endif
