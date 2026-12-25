#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    public import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Field {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never>, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public let policy: IETF.RFC.`9112`.Field.ObsFold.Policy

            public init(policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .rejected) {
                self.policy = policy
            }
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Field.Coder {

        public typealias Output = IETF.RFC.`9110`.Field

        public typealias Failure = IETF.RFC.`9112`.Field.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
            let nameBytes = Scanning.take(&input) { byte in
                byte.bitPattern != 0x3A && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            guard let colon = input.next(), colon.bitPattern == 0x3A else {
                throw .missingColon
            }
            guard !nameBytes.isEmpty else { throw .emptyName }
            guard let last = nameBytes.last, last.bitPattern != 0x20, last.bitPattern != 0x09 else {
                throw .whitespaceBeforeColon
            }

            var value = Array(Scanning.trimmed(Scanning.line(&input)))
            try fold(&input, into: &value)

            let name: IETF.RFC.`9110`.Field.Name
            do throws(IETF.RFC.`9110`.Field.Name.Error) {
                name = try IETF.RFC.`9110`.Field.Name(Scanning.text(nameBytes))
            } catch {
                throw .name(error)
            }

            do throws(IETF.RFC.`9110`.Field.Error) {
                return IETF.RFC.`9110`.Field(name: name, value: try IETF.RFC.`9110`.Field.Value(value))
            } catch {
                throw .value(Scanning.text(value))
            }
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(Failure) {
            do throws(IETF.RFC.`9110`.Field.Name.Error) {
                _ = try IETF.RFC.`9110`.Field.Name(output.name.description)
            } catch {
                throw .name(error)
            }
            let text = output.value.text
            guard !text.utf8.contains(where: Scanning.isForbidden) else { throw .value(text) }

            Scanning.append(output.name.description, to: &buffer)
            buffer.append(Byte(bitPattern: 0x3A))
            buffer.append(Scanning.space)
            output.value.serialize(into: &buffer)
        }

        private borrowing func fold(_ input: inout Input, into value: inout [Byte]) throws(Failure) {
            while true {
                let mark = input.checkpoint
                guard Scanning.terminator(&input) else { return }

                let continuation = input.checkpoint
                guard let byte = input.next(),
                    byte.bitPattern == 0x20 || byte.bitPattern == 0x09
                else {
                    input.seek(to: mark)
                    return
                }

                switch policy {
                case .rejected:
                    input.seek(to: mark)
                    throw .obsoleteLineFolding

                case .space:
                    input.seek(to: continuation)
                    value.append(Scanning.space)
                    value.append(contentsOf: Scanning.trimmed(Scanning.line(&input)))

                case .discard:
                    input.seek(to: continuation)
                    _ = Scanning.line(&input)
                }
            }
        }
    }
#endif
