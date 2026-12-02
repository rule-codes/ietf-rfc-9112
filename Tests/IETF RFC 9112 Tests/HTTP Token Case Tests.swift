import IETF_RFC_9112
import Testing

@Suite
struct `HTTP token case` {
    @Test(arguments: ["Chunked", "CHUNKED", "cHuNkEd"])
    func `a transfer coding name is case-insensitive`(_ name: String) {
        let encoding = IETF.RFC.`9112`.Transfer.Encoding(codingName: name)
        #expect(encoding.isChunked)
        #expect(encoding == .chunked)
        #expect(IETF.RFC.`9112`.Transfer.Encoding.list([.gzip, encoding]).isChunkedFinal)
    }

    @Test
    func `a Kelvin sign does not become an ASCII k in a connection option`() {
        let connection = IETF.RFC.`9112`.Connection(options: ["\u{212A}eep-alive"])
        #expect(!connection.hasKeepAlive)
    }

    @Test
    func `ASCII connection options are case-insensitive`() {
        #expect(IETF.RFC.`9112`.Connection(options: ["Keep-Alive"]).hasKeepAlive)
        #expect(IETF.RFC.`9112`.Connection(options: ["CLOSE"]).hasClose)
    }
}
