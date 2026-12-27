public import IETF_RFC_5322
public import IETF_RFC_9110

extension IETF.RFC.`9112`.Connection {

    @frozen public struct Pipeline: Equatable {

        public private(set) var pending: [Pending]

        public var allowsPipelining: Bool

        public init(allowsPipelining: Bool = true) {
            self.pending = []
            self.allowsPipelining = allowsPipelining
        }
    }
}

extension IETF.RFC.`9112`.Connection.Pipeline {

    public var count: Int {
        pending.count
    }

    public var next: IETF.RFC.`9110`.Method? {
        pending.first?.method
    }

    public var waits: Bool {
        guard let last = pending.last else { return false }
        return !last.method.isIdempotent
    }
}

extension IETF.RFC.`9112`.Connection.Pipeline {

    public mutating func append<Content>(
        _ request: IETF.RFC.`9110`.Message.Request<Content>,
        at moment: IETF.RFC.`5322`.DateTime
    ) -> Bool {
        if !allowsPipelining, !pending.isEmpty { return false }
        if waits { return false }

        pending.append(Pending(method: request.method, moment: moment))
        return true
    }

    public mutating func removeFirst() -> IETF.RFC.`9110`.Method? {
        guard !pending.isEmpty else { return nil }
        return pending.removeFirst().method
    }

    public mutating func removeAll() {
        pending.removeAll()
    }
}

extension IETF.RFC.`9112`.Connection.Pipeline {

    public func age(at moment: IETF.RFC.`5322`.DateTime) -> Duration? {
        guard let oldest = pending.first else { return nil }
        return .seconds(moment.secondsSinceEpoch) - .seconds(oldest.moment.secondsSinceEpoch)
    }

    public func hasTimedOut(at moment: IETF.RFC.`5322`.DateTime, after timeout: Duration) -> Bool {
        guard let age = age(at: moment) else { return false }
        return age > timeout
    }
}

extension IETF.RFC.`9112`.Connection.Pipeline: Swift.Hashable {}
