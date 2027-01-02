#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Coder
    import Cursor
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    private func bytes(_ text: String) -> [Byte] {
        [Byte](utf8: text)
    }

    extension Allocations {
        @Test
        func `IETF.RFC.9112.Version.Coder.parse(_:)`() throws {
            let input = bytes("HTTP/1.1")[...]
            Self.record("IETF.RFC.`9112`.Version.Coder.parse(_:)", expected: 0) {
                var rest = input
                do { Benchmark.consume(try IETF.RFC.`9112`.Version.coder.parse(&rest)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Version.Coder.serialize(_:into:)`() throws {
            var input = bytes("HTTP/1.1")[...]
            let value = try IETF.RFC.`9112`.Version.coder.parse(&input)
            var buffer: [Byte] = []
            buffer.reserveCapacity(1024)
            Self.record("IETF.RFC.`9112`.Version.Coder.serialize(_:into:)", expected: 0) {
                do { try IETF.RFC.`9112`.Version.coder.serialize(value, into: &buffer) } catch {}
                Benchmark.consume(buffer.count)
            }
        }

        @Test
        func `IETF.RFC.9112.Field.Coder.parse(_:)`() throws {
            let input = bytes("Accept-Language:   en-US,en;q=0.5  ")[...]
            Self.record("IETF.RFC.`9112`.Field.Coder.parse(_:)", expected: 1) {
                var rest = input
                do { Benchmark.consume(try IETF.RFC.`9112`.Field.coder.parse(&rest)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Request.Target.Coder.parse(_:)`() throws {
            let input = bytes("/?a[]=1")[...]
            Self.record("IETF.RFC.`9112`.Request.Target.Coder.parse(_:)", expected: 1) {
                var rest = input
                do { Benchmark.consume(try IETF.RFC.`9112`.Request.Target.Coder<ArraySlice<Byte>, [Byte]>(policy: .encoded).parse(&rest)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Request.Target.init(_:method:policy:)`() {
            // CEILING: an origin-form target keeps the array of its path segments.
            Self.record("IETF.RFC.`9112`.Request.Target.init(_:method:policy:)", expected: 1) {
                do { Benchmark.consume(try IETF.RFC.`9112`.Request.Target("/a")) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Request.Line.Coder.serialize(_:into:)`() throws {
            var input = bytes("GET /a?b=c HTTP/1.1")[...]
            let value = try IETF.RFC.`9112`.Request.Line.coder.parse(&input)
            var buffer: [Byte] = []
            buffer.reserveCapacity(1024)
            Self.record("IETF.RFC.`9112`.Request.Line.Coder.serialize(_:into:)", expected: 0) {
                do { try IETF.RFC.`9112`.Request.Line.coder.serialize(value, into: &buffer) } catch {}
                Benchmark.consume(buffer.count)
            }
        }

        @Test
        func `IETF.RFC.9112.Response.Line.Coder.serialize(_:into:)`() throws {
            var input = bytes("HTTP/1.1 200 OK")[...]
            let value = try IETF.RFC.`9112`.Response.Line.coder.parse(&input)
            var buffer: [Byte] = []
            buffer.reserveCapacity(1024)
            Self.record("IETF.RFC.`9112`.Response.Line.Coder.serialize(_:into:)", expected: 0) {
                do { try IETF.RFC.`9112`.Response.Line.coder.serialize(value, into: &buffer) } catch {}
                Benchmark.consume(buffer.count)
            }
        }

        @Test
        func `IETF.RFC.9112.Request.Head.Coder.parse(_:)`() throws {
            let input = bytes("GET /a?b=c HTTP/1.1\r\nHost: example.com\r\nAccept: text/html\r\n\r\n")[...]
            Self.record("IETF.RFC.`9112`.Request.Head.Coder.parse(_:)", expected: 6) {
                var rest = input
                do { Benchmark.consume(try IETF.RFC.`9112`.Request.Head.coder.parse(&rest)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Request.Head.Coder.serialize(_:into:)`() throws {
            var input = bytes("GET /a?b=c HTTP/1.1\r\nHost: example.com\r\nAccept: text/html\r\n\r\n")[...]
            let value = try IETF.RFC.`9112`.Request.Head.coder.parse(&input)
            var buffer: [Byte] = []
            buffer.reserveCapacity(1024)
            Self.record("IETF.RFC.`9112`.Request.Head.Coder.serialize(_:into:)", expected: 0) {
                do { try IETF.RFC.`9112`.Request.Head.coder.serialize(value, into: &buffer) } catch {}
                Benchmark.consume(buffer.count)
            }
        }

        @Test
        func `IETF.RFC.9112.Response.Head.Coder.parse(_:)`() throws {
            let input = bytes("HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\n")[...]
            Self.record("IETF.RFC.`9112`.Response.Head.Coder.parse(_:)", expected: 9) {
                var rest = input
                do { Benchmark.consume(try IETF.RFC.`9112`.Response.Head.coder.parse(&rest)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Response.Head.Coder.serialize(_:into:)`() throws {
            var input = bytes("HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\n")[...]
            let value = try IETF.RFC.`9112`.Response.Head.coder.parse(&input)
            var buffer: [Byte] = []
            buffer.reserveCapacity(1024)
            Self.record("IETF.RFC.`9112`.Response.Head.Coder.serialize(_:into:)", expected: 0) {
                do { try IETF.RFC.`9112`.Response.Head.coder.serialize(value, into: &buffer) } catch {}
                Benchmark.consume(buffer.count)
            }
        }

        @Test
        func `IETF.RFC.9112.Transfer.Coding.Chunked.Coder.parse(_:)`() throws {
            let input = bytes("5;a=b\r\nhello\r\n0\r\nX: y\r\n\r\n")[...]
            Self.record("IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder.parse(_:)", expected: 12) {
                var rest = input
                do { Benchmark.consume(try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&rest)) } catch {}
            }
        }

        @Test
        func `IETF.RFC.9112.Transfer.Coding.Chunked.Coder.serialize(_:into:)`() throws {
            var input = bytes("5;a=b\r\nhello\r\n0\r\nX: y\r\n\r\n")[...]
            let value = try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.parse(&input)
            var buffer: [Byte] = []
            buffer.reserveCapacity(1024)
            Self.record("IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder.serialize(_:into:)", expected: 1) {
                do { try IETF.RFC.`9112`.Transfer.Coding.Chunked.coder.serialize(value, into: &buffer) } catch {}
                Benchmark.consume(buffer.count)
            }
        }
    }
#endif
