public import IETF_RFC_9110

extension IETF.RFC.`9112` {

    @frozen public struct Connection: Sendable, Equatable, Hashable {

        public let options: Set<String>

        public init(options: Set<String>) {
            if options.contains(where: IETF.RFC.`9112`.hasASCIIUppercase) {
                self.options = Set(options.map(IETF.RFC.`9112`.asciiLowercased))
            } else {
                self.options = options
            }
        }
    }
}

extension IETF.RFC.`9112`.Connection {

    public static let close = Self(options: ["close"])

    public static let keepAlive = Self(options: ["keep-alive"])

    public var hasClose: Bool {
        options.contains("close")
    }

    public var hasKeepAlive: Bool {
        options.contains("keep-alive")
    }

    public func persists(over version: IETF.RFC.`9110`.Version) -> Bool {
        if hasClose { return false }
        if version >= IETF.RFC.`9112`.Version.value { return true }
        return hasKeepAlive
    }
}

extension IETF.RFC.`9112`.Connection: CustomStringConvertible {

    public var description: String {
        options.sorted().joined(separator: ", ")
    }
}
