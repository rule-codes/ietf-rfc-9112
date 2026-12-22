#if Coder
    import Byte
    import IETF_RFC_3986
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Host.Coder Tests` {

        @Test
        func `a name and port are read from the field value`() throws {
            let host = try IETF.RFC.`9112`.Host(text: "example.com:8080")
            #expect(host.name == "example.com")
            #expect(host.port == IETF.RFC.`3986`.URI.Port(8080))
            #expect(host.description == "example.com:8080")
        }

        @Test
        func `a bracketed address keeps its brackets`() throws {
            let host = try IETF.RFC.`9112`.Host(text: "[::1]:443")
            #expect(host.name == "[::1]")
            #expect(host.port == IETF.RFC.`3986`.URI.Port(443))
        }

        @Test(arguments: [
            ("http://Example.com:8080/", "example.com"),
            ("http://192.168.100.200:8080/", "192.168.100.200"),
            ("http://[::1]:8080/", "[::1]"),
        ])
        func `the host of a URI keeps its text and port`(_ uri: String, _ name: String) throws {
            let host = try #require(IETF.RFC.`9112`.Host(try IETF.RFC.`3986`.URI(uri)))
            #expect(host.name == name)
            #expect(host.port == IETF.RFC.`3986`.URI.Port(8080))
        }

        @Test
        func `an unbracketed address is rejected`() {
            #expect(throws: IETF.RFC.`9112`.Host.Failure.unclosedBracket("[::1")) {
                try IETF.RFC.`9112`.Host(text: "[::1")
            }
        }

        @Test
        func `a port outside the range is rejected`() {
            #expect(throws: IETF.RFC.`9112`.Host.Failure.invalidPort("99999")) {
                try IETF.RFC.`9112`.Host(text: "example.com:99999")
            }
        }

        @Test
        func `an empty field value is rejected`() {
            #expect(throws: IETF.RFC.`9112`.Host.Failure.empty) {
                try IETF.RFC.`9112`.Host(text: "")
            }
        }

        @Test
        func `an HTTP 1 1 request without a host field is rejected`() throws {
            let request = IETF.RFC.`9112`.Message.Request<[Byte]>(
                method: .get,
                target: .asterisk
            )

            #expect(throws: IETF.RFC.`9112`.Host.Failure.missing) {
                try request.host
            }
        }

        @Test
        func `a request carries the host of its field`() throws {
            let request = IETF.RFC.`9112`.Message.Request<[Byte]>(
                method: .get,
                target: .asterisk,
                headers: [try IETF.RFC.`9110`.Field(name: "Host", value: "example.com")]
            )

            #expect(try request.host == IETF.RFC.`9112`.Host(name: "example.com"))
        }

        @Test
        func `duplicate host fields are rejected`() throws {
            let request = IETF.RFC.`9112`.Message.Request<[Byte]>(
                method: .get,
                target: .asterisk,
                headers: [
                    try IETF.RFC.`9110`.Field(name: "Host", value: "example.com"),
                    try IETF.RFC.`9110`.Field(name: "Host", value: "example.org"),
                ]
            )

            #expect(throws: IETF.RFC.`9112`.Host.Failure.duplicated(count: 2)) {
                try request.host
            }
        }

        @Test
        func `a host disagreeing with an absolute target is rejected`() throws {
            let uri = try IETF.RFC.`3986`.URI("http://example.com/greeting")
            let request = IETF.RFC.`9112`.Message.Request<[Byte]>(
                method: .get,
                target: .absolute(uri),
                headers: [try IETF.RFC.`9110`.Field(name: "Host", value: "example.org")]
            )

            #expect(throws: (any Swift::Error).self) {
                try request.host
            }
        }

        @Test
        func `a host is parsed from a field line and serialized again`() throws {
            var input = ArraySlice([Byte](utf8: " Example.com:8080 \r\n"))
            let host = try IETF.RFC.`9112`.Host.coder.parse(&input)
            #expect(host == IETF.RFC.`9112`.Host(name: "example.com", port: IETF.RFC.`3986`.URI.Port(8080)))
            var buffer: [Byte] = []
            try IETF.RFC.`9112`.Host.Coder<ArraySlice<Byte>, [Byte]>().serialize(host, into: &buffer)
            #expect(String(decoding: buffer.map(\.bitPattern), as: UTF8.self) == "Example.com:8080")
            #expect(Set([host, IETF.RFC.`9112`.Host(name: "EXAMPLE.COM", port: host.port)]).count == 1)
        }
    }
#endif
