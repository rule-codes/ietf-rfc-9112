#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Stream
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    private func bytes(_ text: String) -> [Byte] {
        text.utf8.map(Byte.init(bitPattern:))
    }

    extension Allocations {
        @Test
        func `IETF.RFC.9112.Connection.Server.Decoder.decode(_:)`() throws {
            let input = bytes("GET /a?b=c HTTP/1.1\r\nHost: example.com\r\nAccept: text/html\r\n\r\n")
            var decoder = IETF.RFC.`9112`.Connection.Server.Decoder()
            Self.record("IETF.RFC.`9112`.Connection.Server.Decoder.decode(_:)", expected: 0) {
                do { Benchmark.consume(try decoder.decode(input.span)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Connection.Client.Decoder.decode(_:)`() throws {
            let input = bytes("HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\n")
            var decoder = IETF.RFC.`9112`.Connection.Client.Decoder()
            decoder.expect(.get)
            Self.record("IETF.RFC.`9112`.Connection.Client.Decoder.decode(_:)", expected: 1) {
                do { Benchmark.consume(try decoder.decode(input.span)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Connection.Server.Decoder.end(_:)`() throws {
            let input = bytes("GET /a?b=c HTTP/1.1\r\nHost: example.com\r\nAccept: text/html\r\n\r\n")
            let none: [Byte] = []
            var decoder = IETF.RFC.`9112`.Connection.Server.Decoder()
            _ = try decoder.decode(input.span)
            Self.record("IETF.RFC.`9112`.Connection.Server.Decoder.end(_:)", expected: 0) {
                do { Benchmark.consume(try decoder.end(none.span)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Connection.Client.Decoder.end(_:)`() throws {
            let input = bytes("HTTP/1.1 200 OK\r\n\r\n")
            let none: [Byte] = []
            var decoder = IETF.RFC.`9112`.Connection.Client.Decoder()
            decoder.expect(.get)
            _ = try decoder.decode(input.span)
            Self.record("IETF.RFC.`9112`.Connection.Client.Decoder.end(_:)", expected: 0) {
                do { Benchmark.consume(try decoder.end(none.span)) } catch {}
            }
        }
    }
#endif
