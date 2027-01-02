import Cardinal
import IETF_RFC_9112
import IETF_RFC_9112_Test_Support
import Testing

private struct Text: IETF.RFC.`9112`.Message.Sink.`Protocol` {
    var text = ""

    mutating func write(literal: StaticString) {
        text += "\(literal)"
    }

    mutating func write(text: String) {
        self.text += text
    }
}

@Suite
struct `HTTP.Message.Sink Tests` {

    @Test
    func `a request is written from its text as given`() {
        var sink = Text()

        sink.requestLine(method: "get", target: "/a b", version: (1, 0))
        sink.fieldLine(name: "Host", value: " a ")
        sink.endOfFields()

        #expect(sink.text == "get /a b HTTP/1.0\r\nHost:  a \r\n\r\n")
    }

    @Test
    func `a status line holds its code and reason`() {
        var sink = Text()

        sink.statusLine(version: (12, 0), code: 999, reason: "")

        #expect(sink.text == "HTTP/12.0 999 \r\n")
    }

    @Test
    func `a status line in HTTP 1 1 names its version`() {
        var sink = Text()

        sink.statusLine(version: (1, 1), code: 404, reason: "Not Found")

        #expect(sink.text == "HTTP/1.1 404 Not Found\r\n")
    }

    @Test
    func `a chunked body ends with the last chunk and its trailers`() {
        var sink = Text()

        sink.chunkStart(count: 26)
        sink.chunkEnd()
        sink.lastChunk()
        sink.endOfFields()

        #expect(sink.text == "1a\r\n\r\n0\r\n\r\n")
    }

    @Test
    func `a sink spells a literal as it writes the same text`() {
        #expect(IETF.RFC.`9112`.Message.Sink.Laws.spelling(Text(), "HTTP/1.1", observe: \.text))
    }

    @Test
    func `a sink writes two texts as it writes them joined`() {
        #expect(IETF.RFC.`9112`.Message.Sink.Laws.concatenation(Text(), "Host", ": a", observe: \.text))
    }
}
