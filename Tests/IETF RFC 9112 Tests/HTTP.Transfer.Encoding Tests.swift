import IETF_RFC_9112
import Testing

@Suite
struct `HTTP.Transfer.Encoding Tests` {

    @Test(arguments: ["Chunked", "CHUNKED", "cHuNkEd"])
    func `a transfer coding name is case-insensitive`(_ name: String) {
        let encoding = IETF.RFC.`9112`.Transfer.Encoding(codingName: name)
        #expect(encoding.isChunked)
        #expect(encoding == .chunked)
        #expect(IETF.RFC.`9112`.Transfer.Encoding.list([.gzip, encoding]).isChunkedFinal)
    }

    @Test
    func `a nested list is flattened so the chunked checks see every coding`() {
        let inner = IETF.RFC.`9112`.Transfer.Encoding.list([.gzip, .chunked])
        let encoding = IETF.RFC.`9112`.Transfer.Encoding.list([.chunked, inner])

        #expect(encoding == .list([.chunked, .gzip, .chunked]))
        #expect(encoding.codings == ["chunked", "gzip", "chunked"])
        #expect(encoding.chunkedCount == 2)
        #expect(encoding.isChunkedFinal)
    }

    @Test
    func `chunked inside a nested list is found`() {
        let encoding = IETF.RFC.`9112`.Transfer.Encoding.list([.gzip, .list([.deflate, .chunked])])

        #expect(encoding.hasChunked)
        #expect(encoding.chunkedCount == 1)
        #expect(encoding.isChunkedFinal)
    }

    @Test
    func `a list of codings reads as written and an empty one is not chunked`() {
        #expect(IETF.RFC.`9112`.Transfer.Encoding.list([.gzip, .chunked]).description == "gzip, chunked")
        #expect(!IETF.RFC.`9112`.Transfer.Encoding.list([]).isChunkedFinal)
        #expect(!IETF.RFC.`9112`.Transfer.Encoding.list([.chunked]).isChunked)
    }

    @Test
    func `a single coding counts as chunked once, and any other as none`() {
        #expect(IETF.RFC.`9112`.Transfer.Encoding.chunked.chunkedCount == 1)
        #expect(IETF.RFC.`9112`.Transfer.Encoding.gzip.chunkedCount == 0)
    }
}
