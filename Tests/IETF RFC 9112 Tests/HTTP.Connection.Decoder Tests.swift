#if Coder
    import Byte
    import Cardinal
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Stream
    import Stream_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    private typealias Client = IETF.RFC.`9112`.Connection.Client.Decoder

    private typealias Server = IETF.RFC.`9112`.Connection.Server.Decoder

    private typealias Trailers = IETF.RFC.`9110`.Message.Trailers

    private struct Read<D: Stream.Decoder> where D.Message: Copyable {

        var events: [D.Message] = []

        var failure: Stream.Messages<Stream.Memory.Reader, D>.Failure?

        var clean: Bool { failure == nil }

        var error: D.Failure? { if case .message(let error)? = failure { error } else { nil } }
    }

    private func read<D: Stream.Decoder>(_ decoder: D, _ input: [Byte], piece: Int = 4096) async -> Read<D>
    where D.Message: Copyable {
        let pair = Stream.Memory.pair(capacity: Cardinal(UInt(input.count + 1)))
        _ = await Stream.Laws.finish(pair.first.writer, sending: input)
        var messages = Stream.Messages(pair.second.reader, decoder, limit: 1_048_576, piece: Cardinal(UInt(piece)))
        var read = Read<D>()
        do throws(Stream.Messages<Stream.Memory.Reader, D>.Failure) {
            while let event = try await messages.next() { read.events.append(event) }
        } catch {
            read.failure = error
        }
        return read
    }

    private func joined(_ events: [Client.Event]) -> [Client.Event] {
        var joined: [Client.Event] = []
        for event in events {
            if case .body(let more) = event, case .body(let some)? = joined.last {
                joined.removeLast()
                joined.append(.body(some + more))
            } else {
                joined.append(event)
            }
        }
        return joined
    }

    private func response(_ text: String, answering method: IETF.RFC.`9110`.Method = .get) throws(IETF.RFC.`9112`.Response.Head.Error) -> IETF.RFC.`9112`.Response.Head {
        var input = bytes(text)[...]
        return try IETF.RFC.`9112`.Response.Head.Coder<ArraySlice<Byte>, [Byte]>(answering: method).parse(&input)
    }

    private func request(_ text: String) throws(IETF.RFC.`9112`.Request.Head.Error) -> IETF.RFC.`9112`.Request.Head {
        var input = bytes(text)[...]
        return try IETF.RFC.`9112`.Request.Head.Coder<ArraySlice<Byte>, [Byte]>().parse(&input)
    }

    private func client(expecting methods: IETF.RFC.`9110`.Method..., limits: IETF.RFC.`9112`.Message.Limits = .default) -> Client {
        var decoder = Client(limits: limits)
        for method in methods { decoder.expect(method) }
        return decoder
    }

    private struct Answer {

        let head: String

        let body: String

        let events: [Client.Event]

        var bytes: [Byte] { IETF_RFC_9112_Tests.bytes(head + body) }

        var headCount: Int { IETF_RFC_9112_Tests.bytes(head).count }
    }

    private enum Wrong: Swift.Error {

        case head(IETF.RFC.`9112`.Response.Head.Error)

        case field(IETF.RFC.`9110`.Field.Error)
    }

    private func answers() throws(Wrong) -> (length: Answer, chunked: Answer, none: Answer, untilClose: Answer) {
        let checksum: Trailers
        do throws(IETF.RFC.`9110`.Field.Error) {
            checksum = Trailers([try IETF.RFC.`9110`.Field(name: "Checksum", value: "abc")])
        } catch {
            throw .field(error)
        }
        do throws(IETF.RFC.`9112`.Response.Head.Error) {
            return try answers(checksum)
        } catch {
            throw .head(error)
        }
    }

    private func answers(_ checksum: Trailers) throws(IETF.RFC.`9112`.Response.Head.Error) -> (length: Answer, chunked: Answer, none: Answer, untilClose: Answer) {
        let length = "HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\n"
        let chunked = "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nTrailer: Checksum\r\n\r\n"
        let none = "HTTP/1.1 204 No Content\r\nX: y\r\n\r\n"
        let untilClose = "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\n\r\n"
        return (
            Answer(head: length, body: "hello", events: [.head(try response(length)), .body(bytes("hello")), .end(Trailers())]),
            Answer(
                head: chunked,
                body: "5\r\nhello\r\n6;name=value\r\n world\r\n0\r\nChecksum: abc\r\n\r\n",
                events: [.head(try response(chunked)), .body(bytes("hello world")), .end(checksum)]
            ),
            Answer(head: none, body: "", events: [.head(try response(none)), .end(Trailers())]),
            Answer(head: untilClose, body: "until the close", events: [.head(try response(untilClose)), .body(bytes("until the close")), .end(Trailers())])
        )
    }

    private func step<D: Stream.Decoder>(_ decoder: inout D, _ input: [Byte]) throws(D.Failure) -> Stream.Decoded<D.Message>
    where D.Message: Copyable {
        try decoder.decode(input.span)
    }

    @Suite(.hang)
    struct `HTTP.Connection.Decoder Tests` {

        @Test
        func `the client decoder keeps the laws over answers without a body`() async throws {
            let head = "HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\n"
            let noContent = "HTTP/1.1 204 No Content\r\n\r\n"
            let notModified = "HTTP/1.1 304 Not Modified\r\nETag: \"a\"\r\n\r\n"
            var messages: [(bytes: [Byte], message: Client.Event)] = []
            for (text, method) in [(head, IETF.RFC.`9110`.Method.head), (noContent, .get), (notModified, .get)] {
                messages.append((bytes(text), .head(try response(text, answering: method))))
                messages.append(([], .end(Trailers())))
            }
            let decoder = client(expecting: .head, .get, .get)
            #expect(await Stream.Laws.pieces(of: decoder, messages) == nil)
            #expect(await Stream.Laws.truncation(of: decoder, messages) == nil)
        }

        @Test
        func `the server decoder keeps the laws over requests without a body`() async throws {
            var messages: [(bytes: [Byte], message: Server.Event)] = []
            for text in [
                "GET / HTTP/1.1\r\nHost: a\r\n\r\n",
                "HEAD /x HTTP/1.1\r\nHost: a\r\n\r\n",
                "DELETE /y HTTP/1.1\r\nHost: a\r\nContent-Length: 0\r\n\r\n",
            ] {
                messages.append((bytes(text), .head(try request(text))))
                messages.append(([], .end(Trailers())))
            }
            #expect(await Stream.Laws.pieces(of: Server(), messages) == nil)
            #expect(await Stream.Laws.truncation(of: Server(), messages) == nil)
            #expect(await Stream.Laws.surrender(of: Server(), messages[0]) == nil)
        }

        @Test
        func `the client decoder keeps the law of surrender after a tunnel`() async throws {
            let switching = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: upgrade\r\n\r\n"
            let established = "HTTP/1.1 200 Connection Established\r\n\r\n"
            let first = (bytes: bytes(switching), message: Client.Event.head(try response(switching)))
            #expect(await Stream.Laws.surrender(of: client(expecting: .get), first) == nil)
            let second = (bytes: bytes(established), message: Client.Event.head(try response(established, answering: .connect)))
            #expect(await Stream.Laws.surrender(of: client(expecting: .connect), second) == nil)
        }

        @Test
        func `the same events come out for reads of each size`() async throws {
            let all = try answers()
            let series = [all.length, all.chunked, all.none, all.untilClose]
            let input = series.flatMap(\.bytes)
            let expected = series.flatMap(\.events)
            for piece in 1...input.count {
                let got = await read(client(expecting: .get, .get, .get, .get), input, piece: piece)
                #expect(got.clean, "reads of \(piece)")
                #expect(joined(got.events) == expected, "reads of \(piece)")
            }
        }

        @Test
        func `a cut is a failure, except at the end of an answer or inside a body until close`() async throws {
            let all = try answers()
            for answer in [all.length, all.chunked, all.none, all.untilClose] {
                let input = answer.bytes
                for count in 0...input.count {
                    let got = await read(client(expecting: .get), Array(input[..<count]), piece: 7)
                    let untilClose = answer.body == all.untilClose.body && count >= answer.headCount
                    let clean = count == 0 || count == input.count || untilClose
                    #expect(got.clean == clean, "\(answer.head) cut after \(count) bytes")
                    if count == 0 { #expect(got.events.isEmpty) }
                }
            }
        }

        @Test
        func `the end of an answer comes out while the writer stays open`() async throws {
            let all = try answers()
            for answer in [all.length, all.chunked, all.none] {
                let pair = Stream.Memory.pair()
                var writer = pair.first.writer
                try await Stream.Laws.send(&writer, answer.bytes)
                var messages = Stream.Messages(pair.second.reader, client(expecting: .get), limit: 65_536)
                var events: [Client.Event] = []
                while let event = try await messages.next() {
                    events.append(event)
                    if case .end = event { break }
                }
                #expect(joined(events) == answer.events)
                try await writer.finish()
                #expect(try await messages.next() == nil)
            }
        }

        @Test
        func `an informational answer comes before the final answer to the same request`() async throws {
            let informational = "HTTP/1.1 100 Continue\r\n\r\n"
            let final = "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\n"
            let got = await read(client(expecting: .post), bytes(informational + informational + final + "hi"))
            #expect(got.clean)
            #expect(
                joined(got.events) == [
                    .head(try response(informational)), .head(try response(informational)), .head(try response(final)), .body(bytes("hi")),
                    .end(Trailers()),
                ]
            )
        }

        @Test
        func `the count of informational answers to one request has a limit`() async throws {
            var limits = IETF.RFC.`9112`.Message.Limits.default
            limits.informational = 2
            let informational = "HTTP/1.1 102 Processing\r\n\r\n"
            let final = "HTTP/1.1 204 No Content\r\n\r\n"
            let met = await read(client(expecting: .get, .get, limits: limits), bytes(informational + informational + final + informational + informational + final))
            #expect(met.clean)
            #expect(met.events.count == 8)
            let exceeded = await read(client(expecting: .get, limits: limits), bytes(informational + informational + informational + final))
            #expect(exceeded.error == .message(.tooManyInformational(limit: 2)))
        }

        @Test
        func `a tunnel follows a switch of protocols and a successful CONNECT, and surrender gives the rest`() async throws {
            let cases: [(String, IETF.RFC.`9110`.Method)] = [
                ("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: upgrade\r\n\r\n", .get),
                ("HTTP/1.1 200 Connection Established\r\n\r\n", .connect),
            ]
            for (line, method) in cases {
                let pair = Stream.Memory.pair()
                var writer = pair.first.writer
                try await Stream.Laws.send(&writer, bytes(line + "rest"))
                var messages = Stream.Messages(pair.second.reader, client(expecting: method), limit: 65_536)
                #expect(try await messages.next() == .head(try response(line, answering: method)))
                #expect(try await messages.next() == .tunnel)
                #expect(!messages.decoder.connection.isReusable)
                var rest = messages.surrender()
                #expect(await Stream.Laws.finish(writer, sending: bytes(" of it")) == nil)
                let got = await Stream.Laws.collect(&rest)
                #expect(text(got.bytes) == "rest of it")
            }
        }

        @Test
        func `no request is read after a CONNECT on the same connection`() async throws {
            let connect = "CONNECT example.org:443 HTTP/1.1\r\nHost: example.org:443\r\n\r\n"
            let got = await read(Server(), bytes(connect + "GET / HTTP/1.1\r\nHost: a\r\n\r\n"))
            #expect(got.events == [.head(try request(connect)), .end(Trailers())])
            #expect(got.error == .connection(.unexpectedHead))
        }

        @Test
        func `surrender after a CONNECT gives the rest for a tunnel`() async throws {
            let connect = "CONNECT example.org:443 HTTP/1.1\r\nHost: example.org:443\r\n\r\n"
            let pair = Stream.Memory.pair()
            var writer = pair.first.writer
            try await Stream.Laws.send(&writer, bytes(connect + "rest"))
            var messages = Stream.Messages(pair.second.reader, Server(), limit: 65_536)
            #expect(try await messages.next() == .head(try request(connect)))
            #expect(try await messages.next() == .end(Trailers()))
            #expect(!messages.decoder.connection.isReusable)
            var rest = messages.surrender()
            #expect(await Stream.Laws.finish(writer, sending: bytes(" of it")) == nil)
            let got = await Stream.Laws.collect(&rest)
            #expect(text(got.bytes) == "rest of it")
        }

        @Test
        func `a close before the first byte is an end without a message`() async {
            let answer = await read(client(expecting: .get), [])
            #expect(answer.clean && answer.events.isEmpty)
            let request = await read(Server(), [])
            #expect(request.clean && request.events.isEmpty)
        }

        @Test
        func `empty lines before a request are skipped`() async throws {
            let text = "GET / HTTP/1.1\r\nHost: a\r\n\r\n"
            for piece in [1, 2, 64] {
                let got = await read(Server(), bytes("\r\n\n\r\n" + text), piece: piece)
                #expect(got.clean)
                #expect(got.events == [.head(try request(text)), .end(Trailers())])
            }
        }

        @Test
        func `a request with a body comes in pieces`() async throws {
            let head = "POST /a HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n"
            let got = await read(Server(), bytes(head + "3\r\nabc\r\n0\r\n\r\n"), piece: 1)
            #expect(got.clean)
            #expect(got.events.first == .head(try request(head)))
            #expect(got.events.last == .end(Trailers()))
            let body = got.events.flatMap { event -> [Byte] in if case .body(let some) = event { some } else { [] } }
            #expect(text(body) == "abc")
        }

        @Test(
            arguments: [
                ("5\nhello\r\n0\r\n\r\n", IETF.RFC.`9112`.Message.Error.chunked(.missingCRLF)),
                ("5;\r\nhello\r\n0\r\n\r\n", .chunked(.invalidExtension)),
                ("5;\u{301}x\r\nhello\r\n0\r\n\r\n", .chunked(.invalidExtension)),
                ("5;a b\r\nhello\r\n0\r\n\r\n", .chunked(.invalidExtension)),
                ("5;a=\r\nhello\r\n0\r\n\r\n", .chunked(.invalidExtension)),
                ("5;a=\"x\r\nhello\r\n0\r\n\r\n", .chunked(.invalidExtension)),
                ("5;a \r\nhello\r\n0\r\n\r\n", .chunked(.invalidExtension)),
                ("5;a=b\nhello\r\n0\r\n\r\n", .chunked(.missingCRLF)),
                ("5;a=\"x\ny\"\r\nhello\r\n0\r\n\r\n", .chunked(.missingCRLF)),
                ("5\r\nhello\n0\r\n\r\n", .chunked(.missingCRLF)),
                ("5\r\nhello\r\n0\n\r\n", .chunked(.missingCRLF)),
                ("5\rhello\r\n0\r\n\r\n", .bareCarriageReturn),
                ("5;a=b\rhello\r\n0\r\n\r\n", .bareCarriageReturn),
                ("5\r\nhello\r0\r\n\r\n", .chunked(.missingCRLF)),
                ("5\r\nhello\r\n0\r\r\n", .bareCarriageReturn),
                (" 5\r\nhello\r\n0\r\n\r\n", .chunked(.invalidChunkSize)),
                ("5 \r\nhello\r\n0\r\n\r\n", .chunked(.invalidChunkSize)),
                ("10000000000000000\r\n", .chunked(.invalidChunkSize)),
            ]
        )
        func `a chunk line and chunk data end with CRLF alone`(body: String, error: IETF.RFC.`9112`.Message.Error) async {
            let head = "POST /a HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n"
            for piece in [1, 4096] {
                let got = await read(Server(), bytes(head + body), piece: piece)
                #expect(got.error == .message(error), "reads of \(piece)")
            }
        }

        @Test(arguments: ["5;a=b", "5 ;a=b", "5; a = b ;c", "5;x=\"\u{FF}\""])
        func `a chunk extension is passed over, octet for octet`(line: String) async {
            let head = "POST /a HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n"
            let got = await read(Server(), bytes(head + line + "\r\nhello\r\n0\r\n\r\n"))
            #expect(got.clean)
        }

        @Test
        func `a trailer field line may end with a line feed alone`() async throws {
            let head = "POST /a HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n"
            for piece in [1, 4096] {
                let got = await read(Server(), bytes(head + "3\r\nabc\r\n0\r\nX: y\n\n"), piece: piece)
                #expect(got.clean, "reads of \(piece)")
                let body = got.events.flatMap { event -> [Byte] in if case .body(let some) = event { some } else { [] } }
                #expect(text(body) == "abc", "reads of \(piece)")
            }
        }

        @Test(arguments: ["GET / HTTP/2.0\r\nHost: a\r\n\r\n", "PRI * HTTP/2.0\r\n\r\n", "GET / HTTP/0.9\r\n\r\n"])
        func `a request of another major version is refused`(text: String) async {
            let got = await read(Server(), bytes(text))
            #expect(got.events.isEmpty)
            guard case .message(.request(.version))? = got.error else {
                Issue.record("\(String(describing: got.error))")
                return
            }
        }

        @Test
        func `an answer of another major version is refused`() async {
            let got = await read(client(expecting: .get), bytes("HTTP/2.0 200 OK\r\nContent-Length: 0\r\n\r\n"))
            guard case .message(.response(.version))? = got.error else {
                Issue.record("\(String(describing: got.error))")
                return
            }
        }

        @Test
        func `the server decoder reads a forbidden target where the caller chooses it`() async {
            let got = await read(Server(targets: .encoded), bytes("GET /?a[]=1 HTTP/1.1\r\nHost: a\r\n\r\n"))
            #expect(got.clean)
            guard case .head(let head)? = got.events.first else {
                Issue.record("no head")
                return
            }
            #expect(head.line.received == "/?a[]=1")
        }

        @Test
        func `a piece a reader keeps is not written by the next one`() async {
            let head = "POST /a HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n"
            let got = await read(Server(), bytes(head + "3\r\nabc\r\n3\r\ndef\r\n0\r\n\r\n"))
            let pieces = got.events.compactMap { event -> [Byte]? in if case .body(let some) = event { some } else { nil } }
            #expect(pieces.map { text($0) } == ["abc", "def"])
        }

        @Test
        func `each limit holds at its value and fails one byte over`() async throws {
            let head = "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n"
            let input = bytes(head + "5;x=1\r\nhello\r\n0\r\nX: y\r\n\r\n")
            let fields = bytes("Transfer-Encoding: chunked\r\n\r\n").count
            let cases: [(WritableKeyPath<IETF.RFC.`9112`.Message.Limits, Cardinal>, Int, (Cardinal) -> IETF.RFC.`9112`.Message.Error)] = [
                (\.startLine, 15, { .headSectionTooLong(limit: $0) }),
                (\.fieldSection, fields, { .headSectionTooLong(limit: $0) }),
                (\.chunkLine, 5, { .chunkLineTooLong(limit: $0) }),
                (\.trailerSection, 8, { .trailerSectionTooLong(limit: $0) }),
            ]
            for (path, value, failure) in cases {
                let error = failure(Cardinal(UInt(value - 1)))
                for piece in [1, 4096] {
                    var limits = IETF.RFC.`9112`.Message.Limits.default
                    limits[keyPath: path] = Cardinal(UInt(value))
                    let met = await read(client(expecting: .get, limits: limits), input, piece: piece)
                    #expect(met.clean, "\(error) at its value, reads of \(piece)")
                    limits[keyPath: path] = Cardinal(UInt(value - 1))
                    let exceeded = await read(client(expecting: .get, limits: limits), input, piece: piece)
                    #expect(exceeded.error == .message(error), "\(error) one byte over, reads of \(piece)")
                }
            }
        }

        @Test
        func `the field limits hold at their value and fail one byte over`() async {
            let chunked = "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n"
            let head = bytes(chunked + "X-Long-Trailer-Name:   abcdefghijklmnopqrstuvwxyz\r\nb: c\r\n\r\n")
            let cases: [(WritableKeyPath<IETF.RFC.`9112`.Message.Limits, Cardinal>, Int, (Cardinal) -> IETF.RFC.`9112`.Message.Error)] = [
                (\.fieldName, 19, { .fieldNameTooLong(limit: $0) }),
                (\.fieldValue, 26, { .fieldValueTooLong(limit: $0) }),
                (\.fields, 2, { .tooManyFields(limit: $0) }),
            ]
            for (path, value, failure) in cases {
                let error = failure(Cardinal(UInt(value - 1)))
                for piece in [1, 4096] {
                    var limits = IETF.RFC.`9112`.Message.Limits.default
                    limits[keyPath: path] = Cardinal(UInt(value))
                    let met = await read(client(expecting: .get, limits: limits), head, piece: piece)
                    #expect(met.clean, "\(error) at its value, reads of \(piece)")
                    limits[keyPath: path] = Cardinal(UInt(value - 1))
                    let exceeded = await read(client(expecting: .get, limits: limits), head, piece: piece)
                    #expect(exceeded.error == .message(error), "\(error) one byte over, reads of \(piece)")
                }
            }
        }

        @Test
        func `a field line over its limit fails before the line ends`() async {
            var limits = IETF.RFC.`9112`.Message.Limits.default
            limits.fieldValue = 4
            let got = await read(Server(limits: limits), bytes("GET / HTTP/1.1\r\nHost: abcde"))
            #expect(got.error == .message(.fieldValueTooLong(limit: 4)))
        }

        @Test
        func `a section over its limit fails before it ends, each by its own limit`() async {
            var limits = IETF.RFC.`9112`.Message.Limits.default
            limits.fieldSection = 4
            limits.trailerSection = 4
            let line = await read(Server(limits: limits), bytes("GET /abcdefgh"))
            #expect(line.error == .message(.cut))
            let head = await read(Server(limits: limits), bytes("GET / HTTP/1.1\r\nA: bcdef"))
            #expect(head.error == .message(.headSectionTooLong(limit: 4)))
            limits.fieldSection = 64
            let trailers = await read(Server(limits: limits), bytes("POST / HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n0\r\nA: bcdef"))
            #expect(trailers.error == .message(.trailerSectionTooLong(limit: 4)))
        }

        @Test
        func `a limit of zero refuses the first octet of a name and of a value`() async {
            let request = bytes("GET / HTTP/1.1\r\nA: b\r\n\r\n")
            var limits = IETF.RFC.`9112`.Message.Limits.default
            limits.fieldValue = 0
            #expect(await read(Server(limits: limits), request).error == .message(.fieldValueTooLong(limit: 0)))
            limits.fieldName = 0
            #expect(await read(Server(limits: limits), request).error == .message(.fieldNameTooLong(limit: 0)))
        }

        @Test
        func `what follows a colon that begins its line is a value and no name`() async {
            var limits = IETF.RFC.`9112`.Message.Limits.default
            limits.fieldName = 3
            let got = await read(Server(limits: limits), bytes("GET / HTTP/1.1\r\n:abcdef\r\n\r\n"))
            #expect(got.error == .message(.request(.field(.emptyName))))
        }

        @Test
        func `requests with a chunked body follow each other on one connection`() async {
            let request = "POST / HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n1\r\na\r\n0\r\n\r\n"
            let got = await read(Server(), bytes(request + request))
            #expect(got.clean)
            #expect(got.events.count == 6)
        }

        @Test
        func `a request target over its limit fails before the line ends`() async {
            var limits = IETF.RFC.`9112`.Message.Limits.default
            limits.requestTarget = 4
            let got = await read(Server(limits: limits), bytes("GET /abcd"))
            #expect(got.error == .message(.requestTargetTooLong(limit: 4)))
            let met = await read(Server(limits: limits), bytes("GET /abc HTTP/1.1\r\nHost: a\r\n\r\n"))
            #expect(met.clean)
        }

        @Test(arguments: [("\u{0}", "\u{0}"), ("\u{0} / HTTP/1.1", "\u{0}"), ("\r\n\t", "\t"), ("G(T", "G(")])
        func `a byte that no method holds fails before the line ends`(text: String, method: String) async {
            for piece in [1, 4096] {
                let got = await read(Server(), bytes(text), piece: piece)
                #expect(got.error == .message(.request(.line(.invalidMethod(method)))))
            }
        }

        @Test
        func `a space that begins the request line fails before the line ends`() async {
            let got = await read(Server(), bytes(" "))
            #expect(got.error == .message(.request(.line(.emptyMethod))))
        }

        @Test
        func `a byte that no method holds fails behind a complete request`() async throws {
            let text = "GET / HTTP/1.1\r\nHost: a\r\n\r\n"
            let got = await read(Server(), bytes(text + "\u{0}"))
            #expect(got.events == [.head(try request(text)), .end(Trailers())])
            #expect(got.error == .message(.request(.line(.invalidMethod("\u{0}")))))
        }

        @Test
        func `a chunk line that starts with no digit fails before it ends`() async {
            let got = await read(Server(), bytes("POST / HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\nxyz"))
            #expect(got.error == .message(.chunked(.invalidChunkSize)))
        }

        @Test
        func `a large chunked body costs work in proportion to its length`() async throws {
            let chunk = 4_096
            let count = 16 * 1_048_576 / chunk
            var input = bytes("HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n")
            let data = [Byte](repeating: Byte(bitPattern: 0x61), count: chunk)
            for _ in 0..<count {
                input += bytes("1000\r\n")
                input += data
                input += bytes("\r\n")
            }
            input += bytes("0\r\n\r\n")
            let pair = Stream.Memory.pair(capacity: Cardinal(UInt(input.count + 1)))
            _ = await Stream.Laws.finish(pair.first.writer, sending: input)
            var messages = Stream.Messages(pair.second.reader, Counting(inner: client(expecting: .get)), limit: 1_048_576)
            var body = 0
            var ended = false
            while let event = try await messages.next() {
                switch event {
                case .body(let some): body += some.count
                case .end: ended = true
                case .head, .tunnel: break
                }
            }
            #expect(ended)
            #expect(body == chunk * count)
            #expect(messages.decoder.seen <= 3 * input.count)
        }

        @Test
        func `a tunnel is announced once, and no octet after it is read`() throws {
            let head = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: x\r\nConnection: upgrade\r\n\r\n"
            var decoder = client(expecting: .get)
            #expect(try step(&decoder, bytes(head)) == .message(.head(response(head)), consumed: head.utf8.count))
            var closed = decoder
            #expect(try step(&decoder, bytes("rest")) == .message(.tunnel, consumed: 0))
            #expect(try step(&decoder, bytes("rest")) == .more(consumed: 0))
            #expect(try decoder.end(bytes("rest").span) == nil)
            #expect(try closed.end(bytes("rest").span) == .tunnel)
            #expect(try closed.end(bytes("rest").span) == nil)
        }

        @Test
        func `the close gives the end of a message that is whole, and refuses octets nobody read`() throws {
            var answered = client(expecting: .get)
            _ = try step(&answered, bytes("HTTP/1.1 204 No Content\r\n\r\n"))
            #expect(throws: Client.Error.message(.cut)) { try answered.end(bytes("x").span) }
            #expect(try answered.end([Byte]().span) == .end(Trailers()))
            #expect(answered.connection.state == .head)
            #expect(try answered.end([Byte]().span) == nil)

            var asked = Server()
            _ = try step(&asked, bytes("GET / HTTP/1.1\r\n\r\n"))
            #expect(throws: Server.Error.message(.cut)) { try asked.end(bytes("x").span) }
            #expect(try asked.end([Byte]().span) == .end(Trailers()))
            #expect(asked.connection.state == .head)
            #expect(throws: Server.Error.message(.cut)) { try asked.end(bytes("x").span) }
        }

        @Test
        func `a close inside a body of a known length is a cut, and it ends a body until close`() throws {
            var known = Server()
            _ = try step(&known, bytes("POST / HTTP/1.1\r\nContent-Length: 5\r\n\r\n"))
            #expect(throws: Server.Error.message(.cut)) { try known.end([Byte]().span) }

            var open = client(expecting: .get)
            _ = try step(&open, bytes("HTTP/1.1 200 OK\r\n\r\n"))
            #expect(throws: Client.Error.message(.cut)) { try open.end(bytes("x").span) }
            #expect(try open.end([Byte]().span) == .end(Trailers()))
            #expect(open.connection.closed)
            #expect(open.connection.state == .finished)
        }

        @Test
        func `an answer nobody asked for is refused, and so is a message after the last`() async {
            let answer = "HTTP/1.1 204 No Content\r\nConnection: close\r\n\r\n"
            let unasked = await read(client(), bytes(answer))
            #expect(unasked.error == .connection(.responseWithoutRequest))
            let second = await read(client(expecting: .get, .get), bytes(answer + answer))
            #expect(second.events.count == 2)
            #expect(second.error == .connection(.unexpectedHead))
            let request = "GET / HTTP/1.1\r\nConnection: close\r\n\r\n"
            let asked = await read(Server(), bytes(request + request))
            #expect(asked.events.count == 2)
            #expect(asked.error == .connection(.unexpectedHead))
        }

        @Test
        func `a Connection field that is no list of tokens closes nothing`() async {
            let request = "GET / HTTP/1.1\r\nConnection: close, @\r\n\r\n"
            let got = await read(Server(), bytes(request + request))
            #expect(got.clean)
            #expect(got.events.count == 4)
        }

        @Test
        func `a carriage return alone does not stand before a request`() async {
            for piece in [1, 64] {
                let got = await read(Server(), bytes("\rGET / HTTP/1.1\r\n\r\n"), piece: piece)
                #expect(got.error == .message(.bareCarriageReturn))
            }
        }

        @Test
        func `a line feed alone ends an empty line once a request has begun`() async throws {
            let text = "GET / HTTP/1.1\nHost: a\n\n"
            for piece in [1, 64] {
                let got = await read(Server(), bytes(text), piece: piece)
                #expect(got.events == [.head(try request(text)), .end(Trailers())])
            }
        }

        @Test(arguments: [
            ("X\r\n\r\n", IETF.RFC.`9112`.Field.Error.missingColon),
            ("X: a\r\n b\r\n\r\n", .obsoleteLineFolding),
        ])
        func `a trailer that is no field line is refused`(trailer: String, error: IETF.RFC.`9112`.Field.Error) async {
            let got = await read(Server(), bytes("POST / HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n" + trailer))
            #expect(got.error == .message(.trailer(error)))
        }

        @Test
        func `a head decoder that is given fewer octets than before waits for more`() throws {
            let text = "GET / HTTP/1.1\r\nHost: a\r\n\r\n"
            let whole = bytes(text)
            var decoder = Server()
            #expect(try step(&decoder, Array(whole.dropLast())) == .more(consumed: 0))
            #expect(try step(&decoder, Array(whole.prefix(3))) == .more(consumed: 0))
            #expect(try step(&decoder, whole) == .message(.head(request(text)), consumed: whole.count))
        }
    }

    private struct Counting: Stream.Decoder {

        var inner: Client

        var seen = 0

        mutating func decode(_ input: Span<Byte>) throws(Client.Error) -> sending Stream.Decoded<Client.Event> {
            seen += input.count
            return try inner.decode(input)
        }

        mutating func end(_ rest: Span<Byte>) throws(Client.Error) -> sending Client.Event? {
            seen += rest.count
            return try inner.end(rest)
        }
    }
#endif
