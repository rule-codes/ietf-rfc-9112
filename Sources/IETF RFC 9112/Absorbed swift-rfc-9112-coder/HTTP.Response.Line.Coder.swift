#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Response.Line {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public init() {}
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Response.Line.Coder where Input: ~Copyable & ~Escapable {

        public typealias Output = IETF.RFC.`9112`.Response.Line

        public typealias Failure = IETF.RFC.`9112`.Response.Line.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
            let version: IETF.RFC.`9110`.Version
            do throws(IETF.RFC.`9112`.Version.Error) {
                version = try IETF.RFC.`9112`.Version.Coder<Input, Buffer>().parse(&input)
            } catch {
                throw .version(error)
            }

            guard let space = input.next(), space == Scanning.space else { throw .expectedSpace }

            let codeText = Scanning.takeText(&input) { byte in
                byte.bitPattern != 0x20 && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            guard codeText.utf8.count == 3, let code = Int(codeText) else {
                throw .status(codeText)
            }
            guard (100...599).contains(code) else { throw .statusOutOfRange(code) }

            let mark = input.checkpoint
            guard let separator = input.next(), separator == Scanning.space else {
                input.seek(to: mark)
                return Output(version: version, status: IETF.RFC.`9110`.Status(code))
            }

            let reason = Scanning.line(&input)
            return Output(
                version: version,
                status: IETF.RFC.`9110`.Status(code),
                reason: reason.isEmpty ? nil : IETF.RFC.`9110`.Status.Reason(reason)
            )
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(Failure) {
            if let reason = output.reason, reason.bytes.contains(where: { Scanning.isForbidden($0.bitPattern) }) {
                throw .reason(reason)
            }

            Scanning.append(IETF.RFC.`9112`.Version.text(output.version), to: &buffer)
            buffer.append(Scanning.space)
            Scanning.append(String(output.status.code), to: &buffer)
            buffer.append(Scanning.space)

            guard let reason = output.reason else { return }
            buffer.append(contentsOf: reason.bytes)
        }
    }

    extension IETF.RFC.`9112`.Response.Line.Coder: Swift.Equatable where Input: Swift.Equatable, Buffer: Swift.Equatable {}
    extension IETF.RFC.`9112`.Response.Line.Coder: Swift.Hashable where Input: Swift.Hashable, Buffer: Swift.Hashable {}
#endif
