import Cardinal
import IETF_RFC_9110
import IETF_RFC_9112
import Testing

@Suite
struct `HTTP.Connection Tests` {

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

    @Test
    func `close ends persistence on any version`() {
        #expect(!IETF.RFC.`9112`.Connection.close.persists(over: IETF.RFC.`9112`.Version.value))
        #expect(!IETF.RFC.`9112`.Connection.close.persists(over: http10))
    }

    @Test
    func `keep alive revives persistence on HTTP 1 0`() {
        #expect(IETF.RFC.`9112`.Connection.keepAlive.persists(over: http10))
        #expect(!IETF.RFC.`9112`.Connection(options: ["upgrade"]).persists(over: http10))
    }

    @Test
    func `an HTTP 1 1 connection persists without an option`() {
        #expect(IETF.RFC.`9112`.Connection(options: ["upgrade"]).persists(over: IETF.RFC.`9112`.Version.value))
    }

    @Test
    func `options are compared case insensitively`() {
        #expect(IETF.RFC.`9112`.Connection(options: ["Close"]) == .close)
    }

    @Test
    func `a connection lists its options in order`() {
        let connection = IETF.RFC.`9112`.Connection(options: ["upgrade", "close"])
        #expect(connection.description == "close, upgrade")
    }
}

@Suite
struct `HTTP.Connection.State Tests` {

    @Test
    func `an HTTP 1 1 connection is persistent until close is requested`() {
        var state = IETF.RFC.`9112`.Connection.State()
        #expect(state.isPersistent)

        state.apply(.close)
        #expect(!state.isPersistent)
    }

    @Test
    func `an HTTP 1 0 connection becomes persistent on keep alive`() {
        var state = IETF.RFC.`9112`.Connection.State(version: http10)
        #expect(!state.isPersistent)

        state.apply(.keepAlive)
        #expect(state.isPersistent)
    }

    @Test
    func `resetting restores the version default`() {
        var state = IETF.RFC.`9112`.Connection.State()
        state.close()
        state.reset()
        #expect(state.isPersistent)
    }
}

@Suite
struct `HTTP.Connection.Client Tests` {

    @Test
    func `a response without an outstanding request is rejected`() {
        var client = IETF.RFC.`9112`.Connection.Client()
        #expect(throws: IETF.RFC.`9112`.Connection.Client.Error.responseWithoutRequest) {
            try client.apply(.head(Self.head(.length(2)), connection: nil))
        }
    }

    @Test
    func `a message returns the client to the head state`() throws {
        var client = IETF.RFC.`9112`.Connection.Client()
        client.expect(.get)
        #expect(client.answering == .get)

        try client.apply(.head(Self.head(.length(2)), connection: nil))
        #expect(client.state == .body(.length(2)))
        #expect(client.outstanding == 0)

        try client.apply(.end)
        #expect(client.state == .head)
        #expect(client.isReusable)
    }

    @Test
    func `an informational answer keeps its request outstanding`() throws {
        var client = IETF.RFC.`9112`.Connection.Client()
        client.expect(.post)

        try client.apply(.head(.init(line: .init(status: .init(100))), connection: nil))
        #expect(client.state == .head)
        #expect(client.outstanding == 1)

        try client.apply(.head(Self.head(.length(2)), connection: nil))
        #expect(client.state == .body(.length(2)))
        #expect(client.outstanding == 0)
    }

    @Test
    func `a switch of protocols tunnels the connection`() throws {
        var client = IETF.RFC.`9112`.Connection.Client()
        client.expect(.get)

        try client.apply(.head(.init(line: .init(status: .init(101))), connection: nil))
        #expect(client.state == .tunnelled)
        #expect(client.outstanding == 0)
    }

    @Test
    func `a close option finishes the connection after the message`() throws {
        var client = IETF.RFC.`9112`.Connection.Client()
        client.expect(.get)

        try client.apply(.head(Self.head(.length(0)), connection: .close))
        try client.apply(.end)

        #expect(client.state == .finished)
        #expect(!client.isReusable)
    }

    @Test
    func `an HTTP 1 0 answer finishes the connection unless it asks to keep it`() throws {
        let head = IETF.RFC.`9112`.Response.Head(line: .init(version: http10, status: .ok), headers: [], length: .length(0))
        for option in [nil, IETF.RFC.`9112`.Connection.keepAlive] {
            var client = IETF.RFC.`9112`.Connection.Client()
            client.expect(.get)
            try client.apply(.head(head, connection: option))
            try client.apply(.end)
            #expect(client.isReusable == (option != nil))
        }
    }

    @Test
    func `a tunnel leaves the connection unusable for messages`() throws {
        var client = IETF.RFC.`9112`.Connection.Client()
        client.expect(.connect)

        try client.apply(.head(Self.head(.tunnel), connection: nil))
        #expect(client.state == .tunnelled)
        #expect(!client.isReusable)
    }

    @Test
    func `a peer close finishes a body read until close`() throws {
        var client = IETF.RFC.`9112`.Connection.Client()
        client.expect(.get)

        try client.apply(.head(Self.head(.untilClose), connection: nil))
        try client.apply(.close)

        #expect(client.closed)
        #expect(client.state == .finished)
    }

    @Test(arguments: [nil, IETF.RFC.`9112`.Connection.keepAlive])
    func `a CONNECT request finishes the connection whatever it asks`(option: IETF.RFC.`9112`.Connection?) throws {
        let head = IETF.RFC.`9112`.Request.Head(line: .init(method: .connect, target: .asterisk))
        var server = IETF.RFC.`9112`.Connection.Server()

        try server.apply(.head(head, connection: option))
        try server.apply(.end)

        #expect(server.state == .finished)
        #expect(!server.isReusable)
    }

    @Test
    func `a head inside a body and an end outside one are refused`() throws {
        var client = IETF.RFC.`9112`.Connection.Client()
        client.expect(.get)
        client.expect(.get)
        #expect(throws: IETF.RFC.`9112`.Connection.Client.Error.unexpectedEnd) { try client.apply(.end) }

        try client.apply(.head(Self.head(.length(2)), connection: nil))
        #expect(client.isReusable)
        #expect(throws: IETF.RFC.`9112`.Connection.Client.Error.unexpectedHead) {
            try client.apply(.head(Self.head(.length(2)), connection: nil))
        }
    }

    @Test
    func `a peer close leaves a body of a known length unfinished`() throws {
        var client = IETF.RFC.`9112`.Connection.Client()
        client.expect(.get)

        try client.apply(.head(Self.head(.length(2)), connection: nil))
        try client.apply(.close)

        #expect(client.closed)
        #expect(client.state == .body(.length(2)))
    }

    static func head(_ length: IETF.RFC.`9112`.Message.Body.Length) -> IETF.RFC.`9112`.Response.Head {
        .init(
            line: .init(status: .ok),
            headers: [],
            length: length
        )
    }
}

@Suite
struct `HTTP.Connection.Server Tests` {

    @Test
    func `a request is read and the connection is reused`() throws {
        var server = IETF.RFC.`9112`.Connection.Server()

        try server.apply(.head(Self.head(.length(4)), connection: nil))
        #expect(server.isReadingBody)

        try server.apply(.end)
        #expect(server.state == .head)
        #expect(server.isReusable)
    }

    @Test
    func `a close delimited request is rejected`() {
        var server = IETF.RFC.`9112`.Connection.Server()
        #expect(throws: IETF.RFC.`9112`.Connection.Server.Error.closeDelimitedRequest) {
            try server.apply(.head(Self.head(.untilClose), connection: nil))
        }
    }

    @Test
    func `a close option finishes the connection after the message`() throws {
        var server = IETF.RFC.`9112`.Connection.Server()

        try server.apply(.head(Self.head(.none), connection: .close))
        try server.apply(.end)

        #expect(server.state == .finished)
        #expect(!server.isReusable)
    }

    @Test
    func `an HTTP 1 0 request finishes the connection unless it asks to keep it`() throws {
        let head = IETF.RFC.`9112`.Request.Head(line: .init(method: .get, target: .asterisk, version: http10))
        for option in [nil, IETF.RFC.`9112`.Connection.keepAlive] {
            var server = IETF.RFC.`9112`.Connection.Server()
            try server.apply(.head(head, connection: option))
            try server.apply(.end)
            #expect(server.isReusable == (option != nil))
        }
    }

    @Test(arguments: [nil, IETF.RFC.`9112`.Connection.keepAlive])
    func `a CONNECT request finishes the connection whatever it asks`(option: IETF.RFC.`9112`.Connection?) throws {
        let head = IETF.RFC.`9112`.Request.Head(line: .init(method: .connect, target: .asterisk))
        var server = IETF.RFC.`9112`.Connection.Server()

        try server.apply(.head(head, connection: option))
        try server.apply(.end)

        #expect(server.state == .finished)
        #expect(!server.isReusable)
    }

    @Test
    func `a head inside a body and an end outside one are refused`() throws {
        var server = IETF.RFC.`9112`.Connection.Server()
        #expect(!server.isReadingBody)
        #expect(throws: IETF.RFC.`9112`.Connection.Server.Error.unexpectedEnd) { try server.apply(.end) }

        try server.apply(.head(Self.head(.length(4)), connection: nil))
        #expect(throws: IETF.RFC.`9112`.Connection.Server.Error.unexpectedHead) {
            try server.apply(.head(Self.head(.none), connection: nil))
        }
    }

    @Test
    func `a peer close finishes the connection at once`() throws {
        var server = IETF.RFC.`9112`.Connection.Server()
        try server.apply(.close)

        #expect(server.closed)
        #expect(server.state == .finished)
        #expect(!server.isReusable)
    }

    static func head(_ length: IETF.RFC.`9112`.Message.Body.Length) -> IETF.RFC.`9112`.Request.Head {
        .init(
            line: .init(method: .get, target: .asterisk),
            headers: [],
            length: length
        )
    }
}
