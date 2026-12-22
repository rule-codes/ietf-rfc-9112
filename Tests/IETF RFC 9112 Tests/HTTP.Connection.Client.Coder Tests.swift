#if Coder
    import Byte
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Connection.Client.Coder Tests` {

        @Test
        func `a response is delivered as head body and end`() throws {
            var client = IETF.RFC.`9112`.Connection.Client.Coder()
            client.expect(.get)

            try client.receive(bytes("HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nhello"))

            let head = try client.next()
            guard case .head(let response)? = head else {
                Issue.record("expected a head event")
                return
            }
            #expect(response.length == .length(5))

            let body = try client.next()
            guard case .body(let content)? = body else {
                Issue.record("expected a body event")
                return
            }
            #expect(text(content) == "hello")

            let end = try client.next()
            guard case .end? = end else {
                Issue.record("expected an end event")
                return
            }

            let isReusable = client.isReusable
            #expect(isReusable)
        }

        @Test
        func `a response arriving without a request is rejected`() throws {
            var client = IETF.RFC.`9112`.Connection.Client.Coder()
            try client.receive(bytes("HTTP/1.1 200 OK\r\n\r\n"))

            do throws(IETF.RFC.`9112`.Connection.Client.Coder.Error) {
                _ = try client.next()
                Issue.record("a response without a request was accepted")
            } catch {
                #expect(error == .connection(.responseWithoutRequest))
            }
        }

        @Test
        func `a response without a length lasts until the peer closes`() throws {
            var client = IETF.RFC.`9112`.Connection.Client.Coder()
            client.expect(.get)
            let outstanding = client.outstanding
            #expect(outstanding == 1)
            try client.receive(bytes("HTTP/1.1 200 OK\r\n\r\nfirst"))
            let unconsumed = client.unconsumed
            #expect(unconsumed > 0)
            _ = try client.next()
            guard case .body(let content)? = try client.next() else {
                Issue.record("expected a body event")
                return
            }
            #expect(text(content) == "first")
            let waiting = try client.next()
            #expect(waiting == nil)
            client.peerClosed()
            guard case .end? = try client.next() else {
                Issue.record("expected an end event")
                return
            }
            let terminal = client.finish()
            #expect(terminal == .clean)
        }

        @Test
        func `bytes not yet read are handed back`() throws {
            var client = IETF.RFC.`9112`.Connection.Client.Coder()
            try client.receive(bytes("HTTP/1.1"))
            let rest = client.surrender()
            #expect(rest == bytes("HTTP/1.1"))
        }
    }

    @Suite
    struct `HTTP.Connection.Server.Coder Tests` {

        @Test
        func `a request is delivered as head and end`() throws {
            var server = IETF.RFC.`9112`.Connection.Server.Coder()
            try server.receive(bytes("GET / HTTP/1.1\r\nHost: example.com\r\n\r\n"))

            let head = try server.next()
            guard case .head(let request)? = head else {
                Issue.record("expected a head event")
                return
            }
            #expect(request.line.method == .get)

            let end = try server.next()
            guard case .end? = end else {
                Issue.record("expected an end event")
                return
            }

            let isReusable = server.isReusable
            #expect(isReusable)
        }

        @Test
        func `a request body is being read until its length has arrived`() throws {
            var server = IETF.RFC.`9112`.Connection.Server.Coder()
            try server.receive(bytes("POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 4\r\n\r\nab"))
            _ = try server.next()
            let reading = server.isReadingBody
            let unconsumed = server.unconsumed
            #expect(reading)
            #expect(unconsumed == 2)
            let terminal = server.finish()
            #expect(terminal == .truncated(unconsumed: 2))
        }
    }
#endif
