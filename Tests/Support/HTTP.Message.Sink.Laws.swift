public import IETF_RFC_9112

extension IETF.RFC.`9112`.Message.Sink {

    public enum Laws {}
}

extension IETF.RFC.`9112`.Message.Sink.Laws {

    @inlinable
    public static func spelling<S: IETF.RFC.`9112`.Message.Sink.`Protocol`, O: Equatable>(
        _ sink: S,
        _ literal: StaticString,
        observe: (S) -> O
    ) -> Bool {
        var spelled = sink
        var written = sink
        spelled.write(literal: literal)
        written.write(text: literal.description)
        return observe(spelled) == observe(written)
    }

    @inlinable
    public static func concatenation<S: IETF.RFC.`9112`.Message.Sink.`Protocol`, O: Equatable>(
        _ sink: S,
        _ first: String,
        _ second: String,
        observe: (S) -> O
    ) -> Bool {
        var apart = sink
        var joined = sink
        apart.write(text: first)
        apart.write(text: second)
        joined.write(text: first + second)
        return observe(apart) == observe(joined)
    }
}
