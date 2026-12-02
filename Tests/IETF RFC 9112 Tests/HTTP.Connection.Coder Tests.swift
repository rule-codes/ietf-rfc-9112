#if Coder
    import Byte
    import Coder
    import Cursor
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Connection.Coder Tests` {

        @Test
        func `a connection field reads as its options`() throws {
            var input = bytes("close")[...]

            #expect(try IETF.RFC.`9112`.Connection.coder.parse(&input) == .close)
        }

        @Test
        func `a connection field round trips`() throws {
            var input = bytes("keep-alive, upgrade")[...]
            let connection = try IETF.RFC.`9112`.Connection.coder.parse(&input)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Connection.coder.serialize(connection, into: &buffer)

            #expect(text(buffer) == "keep-alive, upgrade")
        }
    }
#endif
