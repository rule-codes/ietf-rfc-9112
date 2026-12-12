extension IETF.RFC.`9112`.Transfer {
    @frozen public struct Encoding: Sendable, Equatable, Hashable {

        private let storage: Storage

        public init(codingName: String) {
            self.storage = .single(IETF.RFC.`9112`.asciiLowercased(codingName))
        }

        private init(storage: Storage) {
            self.storage = storage
        }
    }
}

extension IETF.RFC.`9112`.Transfer.Encoding {

    public static let chunked = Self(codingName: "chunked")

    public static let gzip = Self(codingName: "gzip")

    public static let compress = Self(codingName: "compress")

    public static let deflate = Self(codingName: "deflate")

    public static func list(_ encodings: [Self]) -> Self {
        guard encodings.contains(where: \.isList) else {
            return Self(storage: .list(encodings))
        }
        var flattened: [Self] = []
        for encoding in encodings {
            switch encoding.storage {
            case .single:
                flattened.append(encoding)

            case .list(let inner):
                flattened.append(contentsOf: inner)
            }
        }
        return Self(storage: .list(flattened))
    }

    private var isList: Bool {
        switch storage {
        case .single:
            return false

        case .list:
            return true
        }
    }

    public var codings: [String] {
        switch storage {
        case .single(let name):
            return [name]

        case .list(let encodings):
            return encodings.flatMap { $0.codings }
        }
    }

    public var isChunked: Bool {
        switch storage {
        case .single(let name):
            return name == "chunked"

        case .list:
            return false
        }
    }

    public var hasChunked: Bool {
        switch storage {
        case .single(let name):
            return name == "chunked"

        case .list(let encodings):
            return encodings.contains { $0.isChunked }
        }
    }

    public var isChunkedFinal: Bool {
        switch storage {
        case .single(let name):
            return name == "chunked"

        case .list(let encodings):
            return encodings.last?.isChunked ?? false
        }
    }

    public var chunkedCount: Int {
        switch storage {
        case .single(let name):
            return name == "chunked" ? 1 : 0

        case .list(let encodings):
            return encodings.filter { $0.isChunked }.count
        }
    }
}

extension IETF.RFC.`9112`.Transfer.Encoding: CustomStringConvertible {
    public var description: String {
        codings.joined(separator: ", ")
    }
}

extension IETF.RFC.`9112` {

    static func asciiLowercased(_ token: String) -> String {
        guard hasASCIIUppercase(token) else { return token }
        return String(decoding: token.utf8.map { (0x41...0x5A).contains($0) ? $0 + 0x20 : $0 }, as: UTF8.self)
    }

    static func hasASCIIUppercase(_ token: String) -> Bool {
        token.utf8.contains { (0x41...0x5A).contains($0) }
    }
}
