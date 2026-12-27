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

        @Test
        func `a field without an option is empty, and one with what is no token is malformed`() {
            typealias Connection = IETF.RFC.`9112`.Connection
            var empty = bytes(" , ")[...]
            #expect(throws: Connection.Error.empty) { try Connection.coder.parse(&empty) }
            var malformed = bytes("close, @")[...]
            #expect(throws: Connection.Error.malformed) { try Connection.coder.parse(&malformed) }
        }

        @Test
        func `an option that is no token is not written`() {
            var buffer: [Byte] = []
            #expect(throws: IETF.RFC.`9112`.Connection.Error.malformed) {
                try IETF.RFC.`9112`.Connection.coder.serialize(.init(options: ["a\r\nb"]), into: &buffer)
            }
        }
    }
#endif
