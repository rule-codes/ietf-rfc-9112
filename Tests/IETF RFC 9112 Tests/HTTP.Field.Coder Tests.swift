#if Coder
    import Byte
    import Coder
    import Cursor
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Field.Coder Tests` {

        @Test
        func `a field line reads as a name and value`() throws {
            var input = bytes("Content-Length: 42")[...]

            let field = try IETF.RFC.`9112`.Field.coder.parse(&input)

            #expect(field.name == .contentLength)
            #expect(field.value.text == "42")
        }

        @Test
        func `a field line round trips`() throws {
            var input = bytes("Host: example.com")[...]
            let field = try IETF.RFC.`9112`.Field.coder.parse(&input)

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Field.coder.serialize(field, into: &buffer)

            #expect(text(buffer) == "Host: example.com")
        }

        @Test
        func `whitespace before the colon is rejected`() {
            var input = bytes("Host : example.com")[...]

            #expect(throws: IETF.RFC.`9112`.Field.Error.whitespaceBeforeColon) {
                try IETF.RFC.`9112`.Field.coder.parse(&input)
            }
        }

        @Test
        func `a line without a colon is rejected`() {
            var input = bytes("Host example.com")[...]

            #expect(throws: IETF.RFC.`9112`.Field.Error.missingColon) {
                try IETF.RFC.`9112`.Field.coder.parse(&input)
            }
        }

        @Test
        func `obsolete line folding is rejected by default`() {
            var input = bytes("Host: example.com\r\n more")[...]

            #expect(throws: IETF.RFC.`9112`.Field.Error.obsoleteLineFolding) {
                try IETF.RFC.`9112`.Field.coder.parse(&input)
            }
        }

        @Test
        func `a folding policy of space joins the continuation`() throws {
            var input = bytes("Subject: first\r\n  second")[...]

            let coder = IETF.RFC.`9112`.Field.Coder<ArraySlice<Byte>, [Byte]>(policy: .space)
            let field = try coder.parse(&input)

            #expect(field.value.text == "first second")
        }

        @Test
        func `a value that is not UTF-8 is read and written octet for octet`() throws {
            let line = bytes("X-Name: caf") + [Byte(bitPattern: 0xE9), Byte(bitPattern: 0xFF)]
            var input = line[...]

            let field = try IETF.RFC.`9112`.Field.coder.parse(&input)
            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Field.coder.serialize(field, into: &buffer)

            #expect(!field.value.isText)
            #expect(buffer == line)
        }

        @Test
        func `a value with NUL is refused`() {
            var input = (bytes("X-Name: a") + [Byte(bitPattern: 0x00)])[...]

            #expect(throws: IETF.RFC.`9112`.Field.Error.value("a\u{0}")) {
                try IETF.RFC.`9112`.Field.coder.parse(&input)
            }
        }

        @Test(arguments: [0x01, 0x0B, 0x7F] as [UInt8])
        func `a received value keeps another control character`(_ control: UInt8) throws {
            var input = (bytes("X-Name: a") + [Byte(bitPattern: control), Byte(bitPattern: 0x62)])[...]
            let field = try IETF.RFC.`9112`.Field.coder.parse(&input)

            #expect(field.value.bytes == bytes("a") + [Byte(bitPattern: control), Byte(bitPattern: 0x62)])
        }

        @Test(arguments: ["kept\r\nX-Other: marked", "kept\nmarked", "kept\rmarked", "kept\u{0}marked"])
        func `a value with CR, LF or NUL is not written`(_ value: String) {
            let field = IETF.RFC.`9110`.Field(name: .host, value: IETF.RFC.`9110`.Field.Value(unchecked: value))
            var buffer: [Byte] = []

            #expect(throws: IETF.RFC.`9112`.Field.Error.value(value)) {
                try IETF.RFC.`9112`.Field.coder.serialize(field, into: &buffer)
            }
            #expect(buffer.isEmpty)
        }

        @Test
        func `a value that is not UTF-8 and holds LF is not written`() {
            let octets = [Byte(bitPattern: 0xE9), Byte(bitPattern: 0x0A)]
            let field = IETF.RFC.`9110`.Field(name: .host, value: IETF.RFC.`9110`.Field.Value(unchecked: octets))
            var buffer: [Byte] = []

            #expect(throws: IETF.RFC.`9112`.Field.Error.self) {
                try IETF.RFC.`9112`.Field.coder.serialize(field, into: &buffer)
            }
        }

        @Test
        func `a name that is not a token is not written`() {
            let field = IETF.RFC.`9110`.Field(name: IETF.RFC.`9110`.Field.Name(unchecked: "X\r\nY"), value: IETF.RFC.`9110`.Field.Value(unchecked: "1"))
            var buffer: [Byte] = []

            #expect(throws: IETF.RFC.`9112`.Field.Error.name(.invalidCharacter(0x0D))) {
                try IETF.RFC.`9112`.Field.coder.serialize(field, into: &buffer)
            }
        }

        @Test(arguments: [
            (": a", IETF.RFC.`9112`.Field.Error.emptyName),
            ("Ho(st: a", .name(.invalidCharacter(0x28))),
            ("Host\t: a", .whitespaceBeforeColon),
        ])
        func `a name that is empty or no token is refused`(line: String, error: IETF.RFC.`9112`.Field.Error) {
            var input = bytes(line)[...]
            #expect(throws: error) { try IETF.RFC.`9112`.Field.coder.parse(&input) }
        }

        @Test
        func `a folding policy of discard drops each continuation`() throws {
            var input = bytes("Subject: first\r\n  second\r\n\tthird\r\nHost: a")[...]

            let field = try IETF.RFC.`9112`.Field.Coder<ArraySlice<Byte>, [Byte]>(policy: .discard).parse(&input)

            #expect(field.value.text == "first")
            #expect(text(Array(input)) == "\r\nHost: a")
        }

        @Test(arguments: ["a b", " a b", "\t a b \t", "a b "])
        func `a value loses the white space around it and keeps that inside`(written: String) throws {
            var input = bytes("X:\(written)\r\n")[...]
            #expect(try IETF.RFC.`9112`.Field.coder.parse(&input).value.text == "a b")
        }

        @Test
        func `a value of white space alone is empty`() throws {
            var input = bytes("X: \t \r\n")[...]
            #expect(try IETF.RFC.`9112`.Field.coder.parse(&input).value.text.isEmpty)
        }

        @Test(arguments: ["\r\nB: c", "\rB: c", "\r", "\n", "\nB: c", ""])
        func `a field line leaves all that follows its value`(rest: String) throws {
            var input = bytes("A: b\(rest)")[...]
            #expect(try IETF.RFC.`9112`.Field.coder.parse(&input).value.text == "b")
            #expect(text(Array(input)) == rest)
        }

        @Test(arguments: ["caf\u{E9}", "a \u{1F600}", "a long value of more than fifteen bytes"])
        func `a value keeps its text without the white space around it`(value: String) throws {
            var input = bytes("X: \t\(value)\t \r\nB: c")[...]

            let field = try IETF.RFC.`9112`.Field.coder.parse(&input)

            #expect(field.value == IETF.RFC.`9110`.Field.Value(unchecked: value))
            #expect(text(Array(input)) == "\r\nB: c")
        }

        @Test
        func `a line that goes on is refused before its name and its value are`() {
            var input = bytes("Ho(st: a\u{0}\r\n b")[...]

            #expect(throws: IETF.RFC.`9112`.Field.Error.obsoleteLineFolding) { try IETF.RFC.`9112`.Field.coder.parse(&input) }
        }

        @Test
        func `an empty value with a continuation is that continuation after a space`() throws {
            var input = bytes("X:\r\n b\r\n\tc\r\n")[...]

            let field = try IETF.RFC.`9112`.Field.Coder<ArraySlice<Byte>, [Byte]>(policy: .space).parse(&input)

            #expect(field.value.text == "b c")
            #expect(text(Array(input)) == "\r\n")
        }
    }
#endif
