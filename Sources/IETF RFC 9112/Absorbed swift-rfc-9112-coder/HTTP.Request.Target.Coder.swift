#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    import IETF_RFC_3986
    public import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Request.Target {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never>, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public let method: IETF.RFC.`9110`.Method

            public let policy: IETF.RFC.`9112`.Request.Target.Policy

            public init(method: IETF.RFC.`9110`.Method = .get, policy: IETF.RFC.`9112`.Request.Target.Policy = .rejected) {
                self.method = method
                self.policy = policy
            }
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Request.Target.Coder {

        public typealias Output = IETF.RFC.`9112`.Request.Target

        public borrowing func parse(_ input: inout Input) throws(IETF.RFC.`9112`.Request.Target.Failure) -> Output {
            let token = Scanning.take(&input) { byte in
                byte.bitPattern != 0x20 && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            return try read(token).target
        }

        func read(_ token: [Byte]) throws(IETF.RFC.`9112`.Request.Target.Failure) -> (target: Output, received: String?) {
            guard !token.isEmpty else { throw .empty }
            let arrived = Scanning.text(token)
            let text =
                switch policy {
                case .rejected: arrived
                case .encoded: IETF.RFC.`9112`.Request.Target.encoded(arrived, method: method)
                }
            let target = try IETF.RFC.`9112`.Request.Target(text, method: method)
            return (target, target.text.utf8.elementsEqual(token.lazy.map(\.bitPattern)) ? nil : arrived)
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(IETF.RFC.`9112`.Request.Target.Failure) {
            Scanning.append(output.text, to: &buffer)
        }
    }

    extension IETF.RFC.`9112`.Request.Target {

        init(_ text: String, method: IETF.RFC.`9110`.Method) throws(Failure) {
            if text == "*" {
                self = .asterisk
                return
            }

            if method != .connect, text.utf8.first != 0x2F, text.contains("://") {
                do throws(IETF.RFC.`3986`.Error) {
                    self = .absolute(try IETF.RFC.`3986`.URI(text))
                    return
                } catch {
                    throw .absolute
                }
            }

            if method == .connect {
                let authority: IETF.RFC.`3986`.URI.Authority
                do throws(IETF.RFC.`3986`.URI.Authority.Error) {
                    authority = try IETF.RFC.`3986`.URI.Authority(text)
                } catch {
                    throw .authority
                }
                guard authority.host != .registeredName(""), authority.unheldPort == nil else { throw .authority }
                self = .authority(authority)
                return
            }

            let mark = text.firstIndex(of: "?")

            let path: IETF.RFC.`3986`.URI.Path
            do throws(IETF.RFC.`3986`.URI.Path.Error) {
                path = try IETF.RFC.`3986`.URI.Path(mark.map { String(text[..<$0]) } ?? text)
            } catch {
                throw .path
            }

            guard let mark else {
                self = .origin(path: path, query: nil)
                return
            }

            do throws(IETF.RFC.`3986`.URI.Query.Error) {
                self = .origin(path: path, query: try IETF.RFC.`3986`.URI.Query(String(text[text.index(after: mark)...])))
            } catch {
                throw .query
            }
        }

        static func encoded(_ text: String, method: IETF.RFC.`9110`.Method) -> String {
            let units = text.utf8
            let start: String.Index
            if method == .connect {
                return text
            } else if units.first == 0x2F {
                start = units.startIndex
            } else if let colon = units.firstIndex(of: 0x3A), text[colon...].hasPrefix("://") {
                let authority = units.index(colon, offsetBy: 3)
                start = units[authority...].firstIndex { $0 == 0x2F || $0 == 0x3F } ?? units.endIndex
            } else {
                return text
            }

            func isEscaped(_ unit: UInt8) -> Bool {
                switch unit {
                case 0x22, 0x3C, 0x3E, 0x5B...0x5E, 0x60, 0x7B...0x7D: true
                default: false
                }
            }
            guard units[start...].contains(where: isEscaped) else { return text }

            var encoded = [UInt8](units[..<start])
            for unit in units[start...] {
                switch isEscaped(unit) {
                case true:
                    let digits: [UInt8] = Array("0123456789ABCDEF".utf8)
                    encoded += [0x25, digits[Int(unit >> 4)], digits[Int(unit & 0x0F)]]

                case false:
                    encoded.append(unit)
                }
            }
            return String(decoding: encoded, as: UTF8.self)
        }

        public var text: String {
            switch self {
            case .origin(let path, let query):
                guard let query else { return "\(path)" }
                return "\(path)?\(query)"

            case .absolute(let uri):
                return uri.value

            case .authority(let authority):
                var bytes: [Byte] = []
                IETF.RFC.`3986`.URI.Authority.serialize(authority, into: &bytes)
                return Scanning.text(bytes)

            case .asterisk:
                return "*"
            }
        }
    }
#endif
