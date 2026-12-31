#if Coder
    public import Byte
    import Cardinal
    public import Coder
    public import Cursor
    import Parser
    public import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Response.Head {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public let answering: IETF.RFC.`9110`.Method

            public let policy: IETF.RFC.`9112`.Field.ObsFold.Policy

            public init(
                answering: IETF.RFC.`9110`.Method = .get,
                policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .rejected
            ) {
                self.answering = answering
                self.policy = policy
            }
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Response.Head.Coder where Input: ~Copyable & ~Escapable {

        public typealias Output = IETF.RFC.`9112`.Response.Head

        public typealias Failure = IETF.RFC.`9112`.Response.Head.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
            let line: IETF.RFC.`9112`.Response.Line
            do throws(IETF.RFC.`9112`.Response.Line.Error) {
                line = try IETF.RFC.`9112`.Response.Line.Coder<Input, Buffer>().parse(&input)
            } catch {
                throw .line(error)
            }
            guard Scanning.terminator(&input) else { throw .expectedTerminator }

            var fields: [IETF.RFC.`9110`.Field] = []
            while !Scanning.terminator(&input) {
                if fields.isEmpty { fields.reserveCapacity(8) }
                do throws(IETF.RFC.`9112`.Field.Error) {
                    fields.append(
                        try IETF.RFC.`9112`.Field.Coder<Input, Buffer>(policy: policy).parse(&input)
                    )
                } catch {
                    throw .field(error)
                }
                guard Scanning.terminator(&input) else { throw .expectedTerminator }
            }

            return try Output(line: line, framing: IETF.RFC.`9110`.Message.Headers(fields), answering: answering)
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(Failure) {
            do throws(IETF.RFC.`9112`.Response.Line.Error) {
                try IETF.RFC.`9112`.Response.Line.Coder<Input, Buffer>().serialize(output.line, into: &buffer)
            } catch {
                throw .line(error)
            }
            buffer.append(contentsOf: Scanning.crlf)

            for field in output.headers {
                do throws(IETF.RFC.`9112`.Field.Error) {
                    try IETF.RFC.`9112`.Field.Coder<Input, Buffer>(policy: policy)
                        .serialize(field, into: &buffer)
                } catch {
                    throw .field(error)
                }
                buffer.append(contentsOf: Scanning.crlf)
            }

            buffer.append(contentsOf: Scanning.crlf)
        }
    }

    extension IETF.RFC.`9112`.Response.Head.Error {

        init(_ framing: Framing.Error) {
            switch framing {
            case .transferEncoding(let value): self = .transferEncoding(value)
            case .contentLength(let value): self = .contentLength(value)
            case .conflictingContentLength(let values): self = .conflictingContentLength(values)
            }
        }
    }

    extension IETF.RFC.`9112`.Response.Head.Coder: Swift.Equatable where Input: Swift.Equatable, Buffer: Swift.Equatable {}
    extension IETF.RFC.`9112`.Response.Head.Coder: Swift.Hashable where Input: Swift.Hashable, Buffer: Swift.Hashable {}
#endif
