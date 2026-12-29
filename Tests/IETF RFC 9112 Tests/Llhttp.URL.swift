#if Coder
    import Byte
    import IETF_RFC_3986
    import IETF_RFC_9112
    import Stream

    extension Llhttp.Case {
        private var spans: [String: String] {
            var spans: [String: String] = [:]
            for line in log {
                guard let start = line.firstRange(of: "span[url.") else { continue }
                let rest = line[start.upperBound...]
                spans[String(rest.prefix { $0 != "]" })] = String(rest.drop { $0 != "\"" }.dropFirst().dropLast())
            }
            return spans
        }

        private func target(piece: Int) -> IETF.RFC.`9112`.Request.Target? {
            var request = [Byte](utf8: "GET ")
            request += input
            request += [Byte](utf8: " HTTP/1.1\r\nHost: a\r\n\r\n")
            var decoder = IETF.RFC.`9112`.Connection.Server.Decoder()
            var fed = 0
            while true {
                let arrived = Array(request[..<fed])
                let decoded: Stream.Decoded<IETF.RFC.`9112`.Connection.Server.Decoder.Event>
                do throws(IETF.RFC.`9112`.Connection.Server.Decoder.Error) {
                    decoded = try decoder.decode(arrived.span)
                } catch {
                    return nil
                }
                switch decoded {
                case .message(.head(let head), _): return head.line.target
                case .more(consumed: 0) where fed < request.count: fed = Swift.min(fed + piece, request.count)
                default: return nil
                }
            }
        }

        private static func authority(_ text: String?) -> IETF.RFC.`3986`.URI.Authority? {
            guard let text else { return nil }
            do throws(IETF.RFC.`3986`.URI.Authority.Error) {
                return try IETF.RFC.`3986`.URI.Authority(text)
            } catch {
                return nil
            }
        }

        func urlAgrees(piece: Int) -> Bool {
            let target = target(piece: piece)
            if log.contains(where: { $0.contains(" error code=") }) { return target == nil }
            let spans = spans
            switch target {
            case .origin(let path, let query):
                return spans["schema"] == nil && spans["host"] == nil && spans["fragment"] == nil
                    && spans["path", default: ""] == path.description
                    && spans["query"] == query?.description

            case .absolute(let uri):
                return spans["fragment"] == nil
                    && spans["schema"] == uri.scheme?.value
                    && Self.authority(spans["host"]) == uri.authority
                    && spans["path", default: ""] == uri.path.description
                    && spans["query"] == uri.query?.description

            case .asterisk:
                return spans["path"] == "*"

            case .authority, nil:
                return false
            }
        }
    }
#endif
