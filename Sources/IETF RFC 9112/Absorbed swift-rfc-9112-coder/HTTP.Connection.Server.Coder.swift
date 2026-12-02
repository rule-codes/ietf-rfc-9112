#if Coder
    public import Byte
    public import RFC_9110

    extension IETF.RFC.`9112`.Connection.Server {

        public struct Coder: ~Copyable {

            private var messages: IETF.RFC.`9112`.Message.Coder

            private var server: IETF.RFC.`9112`.Connection.Server

            private var pending: Event?

            public init(
                limits: IETF.RFC.`9112`.Message.Coder.Limits = .default,
                policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .reject
            ) {
                self.messages = IETF.RFC.`9112`.Message.Coder(limits: limits, policy: policy)
                self.server = IETF.RFC.`9112`.Connection.Server()
                self.pending = nil
            }
        }
    }

    extension IETF.RFC.`9112`.Connection.Server.Coder {

        public enum Event: Equatable {

            case head(IETF.RFC.`9112`.Request.Head)

            case body([Byte])

            case end(IETF.RFC.`9110`.Message.Trailers)
        }

        public enum Error: Swift::Error, Equatable {

            case message(IETF.RFC.`9112`.Message.Coder.Error)

            case connection(IETF.RFC.`9112`.Connection.Server.Error)
        }
    }

    extension IETF.RFC.`9112`.Connection.Server.Coder {

        public var unconsumed: Int { messages.unconsumed }

        public var isReusable: Bool { server.isReusable }

        public var isReadingBody: Bool { server.isReadingBody }

        public mutating func receive(_ bytes: [Byte]) throws(Error) {
            let phase: IETF.RFC.`9112`.Message.Coder.Phase
            if case .body = server.state { phase = .body } else { phase = .head }

            do throws(IETF.RFC.`9112`.Message.Coder.Error) {
                try messages.append(bytes, accumulating: phase)
            } catch {
                throw .message(error)
            }
        }
    }

    extension IETF.RFC.`9112`.Connection.Server.Coder {

        public mutating func next() throws(Error) -> Event? {
            if let queued = pending {
                pending = nil
                return queued
            }

            switch server.state {
            case .finished:
                return nil

            case .head:
                let head: IETF.RFC.`9112`.Request.Head?
                do throws(IETF.RFC.`9112`.Message.Coder.Error) {
                    head = try messages.request()
                } catch {
                    throw .message(error)
                }
                guard let head else { return nil }

                do throws(IETF.RFC.`9112`.Connection.Server.Error) {
                    try server.apply(.head(head, connection: Framing.connection(in: head.headers)))
                } catch {
                    throw .connection(error)
                }

                return .head(head)

            case .body(let length):
                let body: IETF.RFC.`9112`.Message.Body?
                do throws(IETF.RFC.`9112`.Message.Coder.Error) {
                    body = try messages.body(length)
                } catch {
                    throw .message(error)
                }
                guard let body else { return nil }

                do throws(IETF.RFC.`9112`.Connection.Server.Error) {
                    try server.apply(.end)
                } catch {
                    throw .connection(error)
                }

                guard !body.content.isEmpty else { return .end(body.trailers) }
                pending = .end(body.trailers)
                return .body(body.content)
            }
        }
    }

    extension IETF.RFC.`9112`.Connection.Server.Coder {

        public consuming func finish() -> IETF.RFC.`9112`.Message.Coder.Terminal {
            messages.finish()
        }
    }
#endif
