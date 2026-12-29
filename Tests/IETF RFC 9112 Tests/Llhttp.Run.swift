#if Coder
    import Byte
    import IETF_RFC_9110
    import IETF_RFC_9112
    import Stream

    extension Llhttp {
        fileprivate typealias Server = IETF.RFC.`9112`.Connection.Server.Decoder

        fileprivate typealias Client = IETF.RFC.`9112`.Connection.Client.Decoder

        fileprivate enum Event {
            case head(Message)
            case body([Byte])
            case end([String])
            case tunnel
        }

        fileprivate static func fields(_ fields: some Swift.Sequence<IETF.RFC.`9110`.Field>) -> [String] {
            fields.map { field in
                var value: [Byte] = []
                field.value.serialize(into: &value)
                return Self.field(field.name.description, String(decoding: value, as: UTF8.self))
            }
        }

        fileprivate static func event(_ event: Server.Event) -> Event {
            switch event {
            case .head(let head):
                return .head(
                    Message(
                        method: head.line.method.description,
                        target: head.line.received ?? head.line.target.text,
                        version: "\(head.line.version.major).\(head.line.version.minor)",
                        fields: fields(head.headers)
                    )
                )

            case .body(let bytes): return .body(bytes)
            case .end(let trailers): return .end(fields(trailers))
            }
        }

        fileprivate static func event(_ event: Client.Event) -> Event {
            switch event {
            case .head(let head):
                return .head(
                    Message(
                        version: "\(head.line.version.major).\(head.line.version.minor)",
                        status: head.line.status.code,
                        reason: String(decoding: head.line.reason?.bytes ?? [], as: UTF8.self),
                        fields: fields(head.headers)
                    )
                )

            case .body(let bytes): return .body(bytes)
            case .end(let trailers): return .end(fields(trailers))
            case .tunnel: return .tunnel
            }
        }
    }

    extension Llhttp.Case {
        private static func drive<D: Stream.Decoder>(
            _ decoder: inout D,
            _ input: [Byte],
            piece: Int,
            stopAfter: Int?,
            outcome: inout Llhttp.Outcome,
            event: (D.Message) -> Llhttp.Event
        ) -> [Byte]? where D.Message: Copyable {
            var buffer: [Byte] = []
            var fed = 0
            var open: Llhttp.Message?
            var ended = 0

            func flush() {
                if let message = open { outcome.messages.append(message) }
                open = nil
            }

            while true {
                let decoded: Stream.Decoded<D.Message>
                do throws(D.Failure) {
                    decoded = try decoder.decode(buffer.span)
                } catch {
                    outcome.isRefused = true
                    flush()
                    return nil
                }
                switch decoded {
                case .message(let message, let consumed):
                    buffer.removeFirst(consumed)
                    switch event(message) {
                    case .head(let head):
                        open?.isComplete = true
                        flush()
                        open = head

                    case .body(let bytes): open?.body += bytes

                    case .end(let trailers):
                        open?.trailers = trailers
                        open?.isComplete = true
                        flush()
                        ended += 1
                        if ended == stopAfter { return buffer }

                    case .tunnel:
                        open?.isComplete = true
                        flush()
                        return buffer
                    }

                case .skipped(let consumed):
                    buffer.removeFirst(consumed)

                case .more(let consumed):
                    buffer.removeFirst(consumed)
                    guard fed < input.count else {
                        flush()
                        return buffer
                    }
                    let next = Swift.min(fed + piece, input.count)
                    buffer += input[fed..<next]
                    fed = next
                }
            }
        }

        private static func close<D: Stream.Decoder>(_ decoder: inout D, _ rest: [Byte]) -> Int where D.Message: Copyable {
            do throws(D.Failure) {
                return try decoder.end(rest.span) == nil ? 0 : 1
            } catch {
                return 2
            }
        }

        func actual(piece: Int) -> Llhttp.Outcome {
            var outcome = Llhttp.Outcome()
            let expected = expected
            let stopAfter = expected.isUpgrade ? expected.messages.count : nil
            let finishes = type.hasSuffix("-finish")
            if type.hasPrefix("response") {
                var decoder = Llhttp.Client()
                for _ in 0..<32 { decoder.expect(skipsBody ? .head : .get) }
                let rest = Self.drive(&decoder, input, piece: piece, stopAfter: stopAfter, outcome: &outcome) {
                    Llhttp.event($0)
                }
                if finishes, let rest { outcome.finish = Self.close(&decoder, rest) }
            } else {
                var decoder = Llhttp.Server()
                let rest = Self.drive(&decoder, input, piece: piece, stopAfter: stopAfter, outcome: &outcome) {
                    Llhttp.event($0)
                }
                if finishes, let rest { outcome.finish = Self.close(&decoder, rest) }
            }
            return outcome
        }

        func agrees(piece: Int) -> Bool {
            if type == "url" { return urlAgrees(piece: piece) }
            let expected = expected
            var actual = actual(piece: piece)
            if expected.isRefused {
                return actual.isRefused && actual.messages.filter(\.isComplete) == expected.messages.filter(\.isComplete)
            }
            if expected.isUpgrade { return actual.messages == expected.messages }
            actual.isUpgrade = false
            return actual == expected
        }
    }
#endif
