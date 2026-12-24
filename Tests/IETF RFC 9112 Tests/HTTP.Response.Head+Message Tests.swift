#if Coder
    import Byte
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Response.Head+Message Tests` {

        @Test
        func `a response head is written from a response and the method it answers`() throws {
            let response = IETF.RFC.`9110`.Message.Response<[Byte]>(
                status: .ok,
                headers: [try IETF.RFC.`9110`.Field(name: "Content-Length", value: "5")]
            )

            let answered = try IETF.RFC.`9112`.Response.Head(response, answering: .get)
            let probed = try IETF.RFC.`9112`.Response.Head(response, answering: .head)

            #expect(answered.line.version == IETF.RFC.`9112`.Version.value)
            #expect(answered.length == .length(5))
            #expect(probed.length == .none)
        }

        @Test
        func `conflicting content lengths are rejected`() throws {
            let response = IETF.RFC.`9110`.Message.Response<[Byte]>(
                status: .ok,
                headers: [try IETF.RFC.`9110`.Field(name: "Content-Length", value: "1, 2")]
            )

            #expect(throws: IETF.RFC.`9112`.Response.Head.Error.conflictingContentLength(["1", "2"])) {
                try IETF.RFC.`9112`.Response.Head(response, answering: .get)
            }
        }
    }
#endif
