import ASCII
public import IETF_RFC_3986

extension IETF.RFC.`9112` {

    @frozen public struct Host {

        public let name: String

        public let port: IETF.RFC.`3986`.URI.Port?

        public init(name: String, port: IETF.RFC.`3986`.URI.Port? = nil) {
            self.name = name
            self.port = port
        }
    }
}

extension IETF.RFC.`9112`.Host: Hashable {

    public func hash(into hasher: inout Hasher) {
        hasher.combine(name.lowercased())
        hasher.combine(port)
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.name.lowercased() == rhs.name.lowercased() && lhs.port == rhs.port
    }
}

extension IETF.RFC.`9112`.Host: CustomStringConvertible {

    public var description: String {
        guard let port else { return name }
        return "\(name):\(port)"
    }
}

extension IETF.RFC.`9112`.Host {

    public init?(_ uri: IETF.RFC.`3986`.URI) {
        guard let host = uri.host else { return nil }
        if let name = host.registeredNameValue {
            self.init(name: name, port: uri.port)
            return
        }
        var codes: [ASCII.Code] = []
        IETF.RFC.`3986`.URI.Host.Text().serialize(host, into: &codes)
        self.init(name: String(decoding: codes.map(\.underlying), as: UTF8.self), port: uri.port)
    }
}
