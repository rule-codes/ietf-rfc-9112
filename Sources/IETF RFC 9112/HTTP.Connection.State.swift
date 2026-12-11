public import IETF_RFC_9110

extension IETF.RFC.`9112`.Connection {

    @frozen public struct State: Equatable, Hashable {

        public private(set) var version: IETF.RFC.`9110`.Version

        public private(set) var persists: Bool

        public private(set) var closeRequested: Bool

        public init(version: IETF.RFC.`9110`.Version = IETF.RFC.`9112`.Version.value) {
            self.version = version
            self.persists = version >= IETF.RFC.`9112`.Version.value
            self.closeRequested = false
        }
    }
}

extension IETF.RFC.`9112`.Connection.State {

    public var isPersistent: Bool {
        !closeRequested && persists
    }

    public mutating func apply(_ connection: IETF.RFC.`9112`.Connection) {
        if connection.hasClose {
            closeRequested = true
            persists = false
            return
        }

        if connection.hasKeepAlive, version < IETF.RFC.`9112`.Version.value {
            persists = true
        }
    }

    public mutating func close() {
        closeRequested = true
        persists = false
    }

    public mutating func reset(version: IETF.RFC.`9110`.Version = IETF.RFC.`9112`.Version.value) {
        self = Self(version: version)
    }
}
