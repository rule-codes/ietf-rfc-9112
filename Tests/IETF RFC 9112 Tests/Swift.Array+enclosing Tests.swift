#if Coder
    import Byte
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite struct `Swift.Array+enclosing Tests` {}

    extension `Swift.Array+enclosing Tests` {
        typealias Message = IETF.RFC.`9110`.Message

        static func bytes(_ text: String) -> [Byte] { [Byte](utf8: text) }

        static func text(_ bytes: [Byte]) -> String { String(decoding: bytes, as: UTF8.self) }

        @Test
        func `a request is written whole, with the length of its content, and read back`() throws {
            var request = Message.Request<[Byte]>(method: .post, target: .init(unchecked: "/box/a?comp=tier"))
            request.headers.append(.init(name: .host, value: .init(unchecked: "a.example")))
            request.content = Self.bytes("hello")
            var written = ArraySlice(try [Byte](enclosing: request))
            #expect(Self.text([Byte](written)) == "POST /box/a?comp=tier HTTP/1.1\r\nHost: a.example\r\nContent-Length: 5\r\n\r\nhello")
            let read = try Message.Request(enclosed: &written)
            #expect(read.method == .post)
            #expect(read.target == request.target)
            #expect(read.content == request.content)
            #expect(written.isEmpty)
        }

        @Test
        func `each message is read from the front, and the next one is left`() throws {
            let first = Message.Request<[Byte]>(method: .delete, target: .init(unchecked: "/a"))
            let second = Message.Request<[Byte]>(method: .get, target: .init(unchecked: "/b"))
            var input = ArraySlice(try [Byte](enclosing: first) + [Byte](enclosing: second))
            #expect(try Message.Request(enclosed: &input) == first)
            #expect(try Message.Request(enclosed: &input) == second)
            #expect(input.isEmpty)
        }

        @Test
        func `a response without a length holds all that follows, and one to HEAD holds nothing`() throws {
            var input = ArraySlice(Self.bytes("HTTP/1.1 404 Not Here\r\nServer: a\r\n\r\ngone"))
            let response = try Message.Response(enclosed: &input, answering: .delete)
            #expect(response.status == .notFound)
            #expect(response.reason?.bytes == Self.bytes("Not Here"))
            #expect(response.content == Self.bytes("gone"))
            #expect(input.isEmpty)
            #expect(Self.text(try [Byte](enclosing: response, answering: .delete)) == "HTTP/1.1 404 Not Here\r\nServer: a\r\n\r\ngone")

            var head = ArraySlice(Self.bytes("HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\n"))
            #expect(try Message.Response(enclosed: &head, answering: .head).content == nil)
        }

        @Test
        func `content in chunks is written and read with its trailers`() throws {
            var response = Message.Response<[Byte]>(status: .ok)
            response.headers.append(.init(name: .transferEncoding, value: .init(unchecked: "chunked")))
            response.content = Self.bytes("hello")
            response.trailers.append(.init(name: .init(unchecked: "X-Sum"), value: .init(unchecked: "1")))
            var input = ArraySlice(try [Byte](enclosing: response, answering: .get))
            #expect(Self.text([Byte](input)) == "HTTP/1.1 200 \r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\nX-Sum: 1\r\n\r\n")
            let read = try Message.Response(enclosed: &input, answering: .get)
            #expect(read.content == response.content)
            #expect(read.trailers == response.trailers)
        }

        @Test
        func `content that differs from the length stated is not written, and a message that is cut is not read`() {
            var request = Message.Request<[Byte]>(method: .put, target: .init(unchecked: "/"))
            request.headers.append(.init(name: .contentLength, value: .init(unchecked: "9")))
            request.content = Self.bytes("hello")
            #expect(throws: IETF.RFC.`9112`.Message.Error.cut) { try [Byte](enclosing: request) }
            for text in ["", "PUT / HTTP/1.1\r\nA: b\r\n", "PUT / HTTP/1.1\r\nContent-Length: 9\r\n\r\nhello"] {
                var input = ArraySlice(Self.bytes(text))
                #expect(throws: IETF.RFC.`9112`.Connection.Server.Decoder.Error.message(.cut)) { try Message.Request(enclosed: &input) }
            }
        }

        @Test
        func `a field that holds a line break is not written`() {
            var request = Message.Request<[Byte]>(method: .delete, target: .init(unchecked: "/a"))
            request.headers.append(.init(name: .init(unchecked: "X-A"), value: .init(unchecked: "1\r\nX-B: 2")))
            #expect(throws: IETF.RFC.`9112`.Message.Error.self) { try [Byte](enclosing: request) }
        }
    }
#endif
