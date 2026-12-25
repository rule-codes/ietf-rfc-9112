public import Cardinal

extension IETF.RFC.`9112`.Message.Sink {
    public protocol `Protocol` {
        mutating func write(literal: StaticString)

        mutating func write(text: String)
    }
}

extension IETF.RFC.`9112`.Message.Sink.`Protocol` {
    public mutating func requestLine(method: String, target: String, version: (major: Int, minor: Int)) {
        write(text: method)
        write(literal: " ")
        write(text: target)
        write(literal: " ")
        write(version: version)
        write(literal: "\r\n")
    }

    public mutating func statusLine(version: (major: Int, minor: Int), code: some BinaryInteger, reason: String) {
        write(version: version)
        write(literal: " ")
        write(text: String(code))
        write(literal: " ")
        write(text: reason)
        write(literal: "\r\n")
    }

    public mutating func fieldLine(name: String, value: String) {
        write(text: name)
        write(literal: ": ")
        write(text: value)
        write(literal: "\r\n")
    }

    public mutating func endOfFields() {
        write(literal: "\r\n")
    }

    public mutating func chunkStart(count: Cardinal) {
        write(text: String(Int(clamping: count), radix: 16))
        write(literal: "\r\n")
    }

    public mutating func chunkEnd() {
        write(literal: "\r\n")
    }

    public mutating func lastChunk() {
        write(literal: "0\r\n")
    }

    private mutating func write(version: (major: Int, minor: Int)) {
        switch (version.major, version.minor) {
        case (1, 0): write(literal: "HTTP/1.0")
        case (1, 1): write(literal: "HTTP/1.1")

        default:
            write(literal: "HTTP/")
            write(text: String(version.major))
            write(literal: ".")
            write(text: String(version.minor))
        }
    }
}
