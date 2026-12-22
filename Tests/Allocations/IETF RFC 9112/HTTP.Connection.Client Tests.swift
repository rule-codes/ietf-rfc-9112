#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    extension Allocations {
        @Test
        func `IETF.RFC.9112.Connection.Client.expect(_:)`() {
            Self.record("IETF.RFC.`9112`.Connection.Client.expect(_:)", expected: 1) {
                var client = IETF.RFC.`9112`.Connection.Client()
                client.expect(.get)
                Benchmark.consume(client)
            }
        }

        @Test
        func `IETF.RFC.9112.Connection.Client.Decoder.expect(_:)`() {
            Self.record("IETF.RFC.`9112`.Connection.Client.Decoder.expect(_:)", expected: 1) {
                var decoder = IETF.RFC.`9112`.Connection.Client.Decoder()
                decoder.expect(.get)
                Benchmark.consume(decoder)
            }
        }
    }
#endif
