import IETF_RFC_5322
import IETF_RFC_9110
import IETF_RFC_9112
import Testing

@Suite
struct `HTTP.Connection.Pipeline Tests` {
    static func moment(_ second: Int) throws -> IETF.RFC.`5322`.DateTime {
        try IETF.RFC.`5322`.DateTime("Tue, 22 Dec 2026 12:00:\(second) +0000")
    }

    static func request(_ method: IETF.RFC.`9110`.Method) -> IETF.RFC.`9110`.Message.Request<[UInt8]> {
        .init(method: method, target: .asterisk)
    }

    @Test
    func `requests queue in order, and nothing follows one that is not idempotent`() throws {
        var pipeline = IETF.RFC.`9112`.Connection.Pipeline()
        let first = try Self.moment(10)
        #expect(pipeline.next == nil)
        #expect(!pipeline.waits)
        let answer1 = pipeline.append(Self.request(.get), at: first)
        #expect(answer1)
        let answer2 = pipeline.append(Self.request(.post), at: first)
        #expect(answer2)
        #expect(pipeline.waits)
        let answer3 = pipeline.append(Self.request(.get), at: first)
        #expect(!answer3)
        #expect(pipeline.count == 2)
        #expect(pipeline.next == .get)
        let removed = pipeline.removeFirst()
        #expect(removed == .get)
        #expect(pipeline.pending == [.init(method: .post, moment: first)])
        pipeline.removeAll()
        let none = pipeline.removeFirst()
        #expect(none == nil)
    }

    @Test
    func `without pipelining one request waits alone`() throws {
        var pipeline = IETF.RFC.`9112`.Connection.Pipeline(allowsPipelining: false)
        let answer4 = pipeline.append(Self.request(.get), at: try Self.moment(10))
        #expect(answer4)
        let answer5 = pipeline.append(Self.request(.get), at: try Self.moment(11))
        #expect(!answer5)
    }

    @Test
    func `the oldest request's age says when it has timed out`() throws {
        var pipeline = IETF.RFC.`9112`.Connection.Pipeline()
        #expect(pipeline.age(at: try Self.moment(10)) == nil)
        #expect(!pipeline.hasTimedOut(at: try Self.moment(10), after: .seconds(1)))
        let answer6 = pipeline.append(Self.request(.get), at: try Self.moment(10))
        #expect(answer6)
        #expect(pipeline.age(at: try Self.moment(15)) == .seconds(5))
        #expect(pipeline.hasTimedOut(at: try Self.moment(15), after: .seconds(4)))
        #expect(!pipeline.hasTimedOut(at: try Self.moment(15), after: .seconds(5)))
    }

    @Test
    func `an age between the farthest moments is whole seconds`() {
        let earliest = IETF.RFC.`5322`.DateTime(secondsSinceEpoch: .min)
        let latest = IETF.RFC.`5322`.DateTime(secondsSinceEpoch: .max)
        var forward = IETF.RFC.`9112`.Connection.Pipeline()
        let queued = forward.append(Self.request(.get), at: earliest)
        #expect(queued)
        #expect(forward.age(at: latest) == .seconds(UInt64.max))
        #expect(forward.hasTimedOut(at: latest, after: .seconds(Int64.max)))
        var backward = IETF.RFC.`9112`.Connection.Pipeline()
        let queuedLast = backward.append(Self.request(.get), at: latest)
        #expect(queuedLast)
        #expect(backward.age(at: earliest) == .zero - .seconds(UInt64.max))
        #expect(!backward.hasTimedOut(at: earliest, after: .zero))
    }
}
