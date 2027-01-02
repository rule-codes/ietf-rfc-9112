#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    import IETF_RFC_3986
    public import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Request.Target {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public let method: IETF.RFC.`9110`.Method

            public let policy: IETF.RFC.`9112`.Request.Target.Policy

            public init(method: IETF.RFC.`9110`.Method = .get, policy: IETF.RFC.`9112`.Request.Target.Policy = .rejected) {
                self.method = method
                self.policy = policy
            }
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Request.Target.Coder where Input: ~Copyable & ~Escapable {

        public typealias Output = IETF.RFC.`9112`.Request.Target

        public borrowing func parse(_ input: inout Input) throws(IETF.RFC.`9112`.Request.Target.Failure) -> Output {
            let token = Scanning.takeText(&input) { byte in
                byte.bitPattern != 0x20 && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            return try read(token).target
        }

        func read(_ arrived: String) throws(IETF.RFC.`9112`.Request.Target.Failure) -> (target: Output, received: String?) {
            let target = try IETF.RFC.`9112`.Request.Target(arrived, method: method, policy: policy)
            return (target, target.text.utf8.elementsEqual(arrived.utf8) ? nil : arrived)
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(IETF.RFC.`9112`.Request.Target.Failure) {
            Scanning.append(try output.written(), to: &buffer)
        }
    }

    extension IETF.RFC.`9112`.Request.Target {

        public init(
            _ text: String,
            method: IETF.RFC.`9110`.Method = .get,
            policy: IETF.RFC.`9112`.Request.Target.Policy = .rejected
        ) throws(Failure) {
            guard !text.isEmpty else { throw .empty }
            switch policy {
            case .rejected: try self.init(accepted: text, method: method)
            case .encoded: try self.init(accepted: Self.encoded(text, method: method), method: method)
            }
        }

        private init(accepted text: String, method: IETF.RFC.`9110`.Method) throws(Failure) {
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
            guard method != .connect else { return text }
            var units = text.utf8[...]
            if units.first != 0x2F {
                units = units.drop { $0 != 0x3A }
                guard units.starts(with: "://".utf8) else { return text }
                units = units.dropFirst(3).drop { $0 != 0x2F && $0 != 0x3F }
            }

            func isEscaped(_ unit: UInt8) -> Bool {
                switch unit {
                case 0x22, 0x3C, 0x3E, 0x5B...0x5E, 0x60, 0x7B...0x7D: true
                default: false
                }
            }
            let escapes = units.count(where: isEscaped)
            guard escapes > 0 else { return text }

            var encoded = ""
            encoded.reserveCapacity(text.utf8.count + 2 * escapes)
            var copied = text.startIndex
            for index in units.indices where isEscaped(units[index]) {
                encoded += text[copied..<index]
                encoded += "%"
                encoded += String(units[index], radix: 16, uppercase: true)
                copied = units.index(after: index)
            }
            encoded += text[copied...]
            return encoded
        }

        func written() throws(Failure) -> String {
            let text = self.text
            guard !text.utf8.contains(where: { $0 <= 0x20 || $0 == 0x7F }) else { throw .forbidden }
            return text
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

    extension IETF.RFC.`9112`.Request.Target.Coder: Swift.Equatable where Input: Swift.Equatable, Buffer: Swift.Equatable {}
    extension IETF.RFC.`9112`.Request.Target.Coder: Swift.Hashable where Input: Swift.Hashable, Buffer: Swift.Hashable {}
#endif
