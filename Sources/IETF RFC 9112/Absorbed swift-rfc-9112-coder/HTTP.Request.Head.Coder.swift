#if Coder
    public import Byte
    import Cardinal
    public import Coder
    public import Cursor
    import Parser
    import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Request.Head {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public let policy: IETF.RFC.`9112`.Field.ObsFold.Policy

            public let targets: IETF.RFC.`9112`.Request.Target.Policy

            public init(
                policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .rejected,
                targets: IETF.RFC.`9112`.Request.Target.Policy = .rejected
            ) {
                self.policy = policy
                self.targets = targets
            }
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Request.Head.Coder where Input: ~Copyable & ~Escapable {

        public typealias Output = IETF.RFC.`9112`.Request.Head

        public typealias Failure = IETF.RFC.`9112`.Request.Head.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
            let line: IETF.RFC.`9112`.Request.Line
            do throws(IETF.RFC.`9112`.Request.Line.Error) {
                line = try IETF.RFC.`9112`.Request.Line.Coder<Input, Buffer>(targets: targets).parse(&input)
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

            return try Output(line: line, framing: IETF.RFC.`9110`.Message.Headers(fields))
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(Failure) {
            do throws(IETF.RFC.`9112`.Request.Line.Error) {
                try IETF.RFC.`9112`.Request.Line.Coder<Input, Buffer>.write(output.line, into: &buffer)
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

    extension IETF.RFC.`9112`.Request.Head.Error {

        init(_ framing: Framing.Error) {
            switch framing {
            case .transferEncoding(let value): self = .transferEncoding(value)
            case .contentLength(let value): self = .contentLength(value)
            case .conflictingContentLength(let values): self = .conflictingContentLength(values)
            }
        }
    }

    extension IETF.RFC.`9112`.Request.Head.Coder: Swift.Equatable where Input: Swift.Equatable, Buffer: Swift.Equatable {}
    extension IETF.RFC.`9112`.Request.Head.Coder: Swift.Hashable where Input: Swift.Hashable, Buffer: Swift.Hashable {}
#endif
