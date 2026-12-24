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

            public init(method: IETF.RFC.`9110`.Method = .get) {
                self.method = method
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
            guard !token.isEmpty else { throw .empty }
            return try IETF.RFC.`9112`.Request.Target(Scanning.text(token), method: method)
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

            if text.contains("://") {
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

            let components = text.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false)

            let path: IETF.RFC.`3986`.URI.Path
            do throws(IETF.RFC.`3986`.URI.Path.Error) {
                path = try IETF.RFC.`3986`.URI.Path(String(components[0]))
            } catch {
                throw .path
            }

            guard components.count == 2 else {
                self = .origin(path: path, query: nil)
                return
            }

            do throws(IETF.RFC.`3986`.URI.Query.Error) {
                self = .origin(path: path, query: try IETF.RFC.`3986`.URI.Query(String(components[1])))
            } catch {
                throw .query
            }
        }

        var text: String {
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
