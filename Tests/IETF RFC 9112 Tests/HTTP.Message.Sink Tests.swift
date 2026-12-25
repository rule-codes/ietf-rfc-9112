import Cardinal
import IETF_RFC_9110
import IETF_RFC_9112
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

        sink.requestLine(method: "get", target: "/a b", version: http10)
        sink.fieldLine(name: "Host", value: " a ")
        sink.endOfFields()

        #expect(sink.text == "get /a b HTTP/1.0\r\nHost:  a \r\n\r\n")
    }

    @Test
    func `a status line holds its code and reason`() throws {
        var sink = Text()

        sink.statusLine(version: try .init(major: 2, minor: 0), status: .init(999), reason: "")

        #expect(sink.text == "HTTP/2.0 999 \r\n")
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
}
