import Cardinal
import IETF_RFC_9110
import IETF_RFC_9112
import Testing

@Suite
struct `HTTP.Message.Body.Length Tests` {

    @Test
    func `a request without framing fields carries no body`() throws {
        #expect(try IETF.RFC.`9112`.Message.Body.Length(.request) == .none)
    }

    @Test
    func `a content length names a fixed body`() throws {
        #expect(try IETF.RFC.`9112`.Message.Body.Length(.request, contentLength: 42) == .length(42))
    }

    @Test
    func `a final chunked coding frames the body`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(.request, transferEncoding: .chunked) == .chunked
        )
    }

    @Test
    func `a request whose chunked coding is not final is rejected`() {
        #expect(throws: IETF.RFC.`9112`.Message.Body.Length.Error.chunkedNotFinal) {
            try IETF.RFC.`9112`.Message.Body.Length(
                .request,
                transferEncoding: .list([.chunked, .gzip])
            )
        }
    }

    @Test
    func `a response whose chunked coding is not final reads until close`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(
                .response(status: .ok, to: .get),
                transferEncoding: .list([.chunked, .gzip])
            ) == .untilClose
        )
    }

    @Test
    func `transfer encoding and content length together are rejected`() {
        #expect(throws: IETF.RFC.`9112`.Message.Body.Length.Error.transferEncodingWithContentLength) {
            try IETF.RFC.`9112`.Message.Body.Length(
                .request,
                transferEncoding: .chunked,
                contentLength: 3
            )
        }
    }

    @Test
    func `a request transfer coding without chunked is rejected`() {
        #expect(throws: IETF.RFC.`9112`.Message.Body.Length.Error.transferEncodingWithoutChunked) {
            try IETF.RFC.`9112`.Message.Body.Length(.request, transferEncoding: .gzip)
        }
    }

    @Test
    func `a response to head carries no body`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(
                .response(status: .ok, to: .head),
                contentLength: 10
            ) == .none
        )
    }

    @Test
    func `a not modified response carries no body`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(
                .response(status: IETF.RFC.`9110`.Status(304), to: .get)
            ) == .none
        )
    }

    @Test
    func `a transfer coding on a not modified response adds no body`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(
                .response(status: IETF.RFC.`9110`.Status(304), to: .get),
                transferEncoding: .chunked
            ) == .none
        )
    }

    @Test
    func `a successful response to connect is a tunnel`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(
                .response(status: .ok, to: .connect)
            ) == .tunnel
        )
    }

    @Test
    func `a response without framing fields reads until close`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(.response(status: .ok, to: .get)) == .untilClose
        )
    }

    @Test
    func `a chunked coding applied twice is rejected`() {
        #expect(throws: IETF.RFC.`9112`.Message.Body.Length.Error.chunkedAppliedMultipleTimes) {
            try IETF.RFC.`9112`.Message.Body.Length(
                .request,
                transferEncoding: .list([.chunked, .chunked])
            )
        }
    }

    @Test
    func `a fixed length reports its octets`() throws {
        let length = try IETF.RFC.`9112`.Message.Body.Length(.request, contentLength: 7)
        #expect(length.fixed == 7)
        #expect(length.hasBody)
        #expect(!length.isChunked)
    }

    @Test
    func `only a length that is known has a fixed count, and only a count above zero is a body`() {
        typealias Length = IETF.RFC.`9112`.Message.Body.Length
        #expect(Length.none.fixed == .zero)
        #expect(!Length.none.hasBody)
        #expect(!Length.length(.zero).hasBody)
        for length in [Length.chunked, .untilClose, .tunnel] {
            #expect(length.fixed == nil)
            #expect(length.hasBody)
        }
        #expect(Length.chunked.isChunked)
    }

    @Test
    func `a response with a transfer coding but without chunked reads until close`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(.response(status: .ok, to: .get), transferEncoding: .gzip) == .untilClose
        )
    }

    @Test(arguments: [100, 199, 204])
    func `an informational answer and one without content carry no body`(code: Int) throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(
                .response(status: IETF.RFC.`9110`.Status(code), to: .get),
                contentLength: 5
            ) == .none
        )
    }

    @Test
    func `a refused CONNECT has a body as any answer has`() throws {
        #expect(
            try IETF.RFC.`9112`.Message.Body.Length(.response(status: .init(407), to: .connect), contentLength: 5) == .length(5)
        )
    }

    @Test
    func `only a close delimited length lasts until the close`() {
        #expect(IETF.RFC.`9112`.Message.Body.Length.untilClose.isUntilClose)
        #expect(!IETF.RFC.`9112`.Message.Body.Length.chunked.isUntilClose)
    }
}
