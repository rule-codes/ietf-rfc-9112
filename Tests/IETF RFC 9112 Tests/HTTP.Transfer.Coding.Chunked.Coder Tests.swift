#if Coder
    import Byte
    import Cardinal
    import Coder
    import Cursor
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Transfer.Coding.Chunked.Coder Tests` {

        @Test
        func `a chunked body reads as its content`() throws {
            var input = bytes("5\r\nhello\r\n0\r\n\r\n")[...]

            let result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)

            #expect(text(result.data) == "hello")
            #expect(result.trailers.isEmpty)
        }

        @Test
        func `chunk extensions are read`() throws {
            var input = bytes("5;name=value\r\nhello\r\n0\r\n\r\n")[...]

            let result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)

            #expect(result.extensions == [[.init(name: "name", value: "value")]])
        }

        @Test
        func `trailers are read after the last chunk`() throws {
            var input = bytes("5\r\nhello\r\n0\r\nExpires: soon\r\n\r\n")[...]

            let result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)

            #expect(result.trailers.count == 1)
            #expect(result.trailers.first?.value.text == "soon")
        }

        @Test
        func `a trailer that is not UTF-8 is read and written octet for octet`() throws {
            let body = bytes("5\r\nhello\r\n0\r\nX-Name: ") + [Byte(bitPattern: 0xE9)] + bytes("\r\n\r\n")
            var input = body[...]

            let result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Transfer.Coding.Chunked.Result.coder.serialize(result, into: &buffer)

            #expect(buffer == body)
        }

        @Test
        func `a trailer with an empty value is kept`() throws {
            var input = bytes("0\r\nX-B:\r\n\r\n")[...]

            let result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)

            #expect(result.trailers.map(\.description) == ["X-B: "])
        }

        @Test(arguments: ["X-A : a", "X-A", ": a", "X A: a", " folded", "X-A: a\u{0}b"])
        func `a trailer that is no field line refuses the message`(line: String) {
            var input = bytes("0\r\nX-B: b\r\n\(line)\r\n\r\n")[...]

            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.invalidTrailer) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            }
        }

        @Test
        func `a chunked body round trips`() throws {
            let result = IETF.RFC.`9112`.Transfer.Coding.Chunked.Result(
                data: bytes("hello"),
                extensions: [[]],
                trailers: []
            )

            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Transfer.Coding.Chunked.Result.coder.serialize(result, into: &buffer)
            #expect(text(buffer) == "5\r\nhello\r\n0\r\n\r\n")

            var input = buffer[...]
            #expect(try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input) == result)
        }

        @Test
        func `a body written piece by piece reads back with its trailers, and an empty piece writes nothing`() throws {
            let coder = IETF.RFC.`9112`.Transfer.Coding.Chunked.coder
            let trailer = IETF.RFC.`9110`.Field(name: .init(unchecked: "Expires"), value: .init(unchecked: "soon"))

            var buffer: [Byte] = []
            try coder.serialize(chunk: bytes("hel"), into: &buffer)
            try coder.serialize(chunk: [], into: &buffer)
            try coder.serialize(chunk: bytes("lo"), into: &buffer)
            try coder.serialize(last: [trailer], into: &buffer)

            #expect(text(buffer) == "3\r\nhel\r\n2\r\nlo\r\n0\r\nExpires: soon\r\n\r\n")
            var input = buffer[...]
            let result = try coder.parse(&input)
            #expect(text(result.data) == "hello")
            #expect(result.trailers == [trailer])
        }

        @Test
        func `a chunk size of zero cannot be built`() {
            #expect(IETF.RFC.`9112`.Transfer.Coding.Chunked.Size(Cardinal.zero) == nil)
        }

        @Test
        func `a body is split into chunks of the given size`() throws {
            let size = try #require(IETF.RFC.`9112`.Transfer.Coding.Chunked.Size(2))
            let coder = IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder<ArraySlice<Byte>, [Byte]>(size: size)
            let result = IETF.RFC.`9112`.Transfer.Coding.Chunked.Result(
                data: bytes("hello"),
                extensions: [],
                trailers: []
            )

            var buffer: [Byte] = []
            try coder.serialize(result, into: &buffer)

            #expect(text(buffer) == "2\r\nhe\r\n2\r\nll\r\n1\r\no\r\n0\r\n\r\n")
        }

        @Test
        func `each chunk takes the extensions at its place, and a chunk past them has none`() throws {
            let size = try #require(IETF.RFC.`9112`.Transfer.Coding.Chunked.Size(2))
            let coder = IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder<ArraySlice<Byte>, [Byte]>(size: size)
            var buffer: [Byte] = []
            try coder.serialize(
                .init(data: bytes("hello"), extensions: [[.init(name: "a")], [.init(name: "b", value: "c")]], trailers: []),
                into: &buffer
            )

            #expect(text(buffer) == "2;a\r\nhe\r\n2;b=c\r\nll\r\n1\r\no\r\n0\r\n\r\n")
        }

        @Test
        func `a chunk size past every length writes one chunk`() throws {
            let size = try #require(IETF.RFC.`9112`.Transfer.Coding.Chunked.Size(.max))
            let coder = IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder<ArraySlice<Byte>, [Byte]>(size: size)
            var buffer: [Byte] = []
            try coder.serialize(.init(data: bytes("hello"), extensions: [], trailers: []), into: &buffer)

            #expect(text(buffer) == "5\r\nhello\r\n0\r\n\r\n")
        }

        @Test
        func `an unfinished chunk is rejected`() {
            var input = bytes("5\r\nhel\r\n")[...]

            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.missingCRLF) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            }
        }

        @Test(arguments: [
            "5\nhello\r\n0\r\n\r\n",
            "5;a=b\nhello\r\n0\r\n\r\n",
            "5;a=\"x\ny\"\r\nhello\r\n0\r\n\r\n",
            "5\r\nhello\n0\r\n\r\n",
            "5\r\nhello\r\n0\n\r\n",
            "5\rhello\r\n0\r\n\r\n",
            "5;a=b\rhello\r\n0\r\n\r\n",
            "5\r\nhello\r0\r\n\r\n",
            "5\r\nhello\r\n0\r\r\n",
        ])
        func `a chunk line and chunk data end with CRLF alone`(body: String) {
            var input = bytes(body)[...]

            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.missingCRLF) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            }
        }

        @Test(arguments: [";5\r\nhello\r\n0\r\n\r\n", "5\r\nhello\r\n;0\r\n\r\n"])
        func `a chunk line begins with its size`(body: String) {
            var input = bytes(body)[...]

            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.invalidChunkSize) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            }
        }

        @Test(arguments: ["0\r\nX: y\r\r\n", "0\r\n\r"])
        func `a bare carriage return ends no trailer line`(body: String) {
            var input = bytes(body)[...]

            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.invalidFormat) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            }
        }

        @Test(arguments: [
            (";name=\"two words\"", "two words"),
            (";name=\"a;b\"", nil),
            (";name=plain", "plain"),
            (";name=\"", "\""),
            (";name=\"open", "\"open"),
        ])
        func `a chunk extension's value loses its quotes only when it has both`(written: String, value: String?) throws {
            var input = ArraySlice([Byte](utf8: "1\(written)\r\na\r\n0\r\n\r\n"))
            let result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            if let value { #expect(result.extensions.first?.first?.value == value) }
        }

        @Test
        func `an extension is written quoted when its value needs it`() {
            typealias Extension = IETF.RFC.`9112`.Transfer.Coding.Chunked.Extension
            #expect(Extension(name: "a").text == ";a")
            #expect(Extension(name: "a", value: "b").text == ";a=b")
            #expect(Extension(name: "a", value: "b c").text == ";a=\"b c\"")
            #expect(Extension(name: "a", value: "b;c").text == ";a=\"b;c\"")
        }

        @Test(arguments: ["kept\r\nX-Other: marked", "kept\nmarked", "kept\rmarked", "kept\u{0}marked"])
        func `a trailer or a chunk extension with CR, LF or NUL is not written`(_ value: String) {
            let trailer = IETF.RFC.`9110`.Field(name: .etag, value: IETF.RFC.`9110`.Field.Value(unchecked: value))
            var buffer: [Byte] = []

            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.invalidTrailer) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.serialize(
                    .init(data: bytes("data"), extensions: [], trailers: [trailer]),
                    into: &buffer
                )
            }
            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.invalidExtension) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.serialize(
                    .init(data: bytes("data"), extensions: [[.init(name: "note", value: value)]], trailers: []),
                    into: &buffer
                )
            }
        }

        @Test
        func `a body that ends inside its chunk is incomplete`() {
            var input = bytes("5\r\nhel")[...]
            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.incompleteChunk) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            }
        }

        @Test
        func `extensions of the last chunk are kept, white space around them is not, and one without a value is dropped`() throws {
            var input = bytes("1; a = b \t;\tc;d=\r\nx\r\n0;last\r\n\r\n")[...]
            let result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            #expect(result.extensions == [[.init(name: "a", value: "b"), .init(name: "c")], [.init(name: "last")]])
        }

        @Test
        func `an extension begins after the whole size`() throws {
            var input = bytes("10;a=b\r\n0123456789abcdef\r\n0\r\n\r\n")[...]
            let result = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            #expect(result.data.count == 16)
            #expect(result.extensions == [[.init(name: "a", value: "b")]])
        }

        @Test
        func `a chunk size is the hexadecimal number before its extensions`() throws {
            for size in 1...300 {
                for digits in [String(size, radix: 16), String(size, radix: 16, uppercase: true), "00" + String(size, radix: 16)] {
                    for rest in ["", ";", ";a=b", " \t;a"] {
                        let data = [Byte](repeating: Byte(bitPattern: 0x61), count: size)
                        var input = (bytes(digits + rest + "\r\n") + data + bytes("\r\n0\r\n\r\n"))[...]
                        #expect(try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input).data == data, "\(digits)\(rest)")
                    }
                }
            }
        }

        @Test
        func `an octet begins a chunk size exactly where it is a hexadecimal digit`() {
            for octet in UInt8.min...UInt8.max {
                var input = ([Byte(bitPattern: octet)] + bytes("0\r\n"))[...]
                let isDigit = octet < 0x80 && Character(Unicode.Scalar(octet)).isHexDigit
                let error: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error =
                    switch octet {
                    case 0x30: .invalidFormat
                    case 0x0A, 0x0D: .missingCRLF
                    default: isDigit ? .incompleteChunk : .invalidChunkSize
                    }
                #expect(throws: error, "\(octet)") { try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input) }
            }
        }

        @Test(arguments: ["7fffffffffffffff", "7FFFFFFFFFFFFFFE", "00007fffffffffffffff"])
        func `a size up to the largest count is read`(line: String) {
            var input = bytes(line + "\r\n")[...]
            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.incompleteChunk) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            }
        }

        @Test(arguments: ["", " ;", "5 ", " 5", " 5;", "1 2;", "g", "-1", "+1", "0x1", "8000000000000000", "ffffffffffffffff", "10000000000000000"])
        func `a line without a size that a count holds is refused`(line: String) {
            var input = bytes(line + "\r\n")[...]
            #expect(throws: IETF.RFC.`9112`.Transfer.Coding.Chunked.Error.invalidChunkSize) {
                try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            }
        }
    }
#endif
