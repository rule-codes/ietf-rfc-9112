#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    public import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Field {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public let policy: IETF.RFC.`9112`.Field.ObsFold.Policy

            public init(policy: IETF.RFC.`9112`.Field.ObsFold.Policy = .rejected) {
                self.policy = policy
            }
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Field.Coder where Input: ~Copyable & ~Escapable {

        public typealias Output = IETF.RFC.`9110`.Field

        public typealias Failure = IETF.RFC.`9112`.Field.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
            let nameText = Scanning.takeText(&input) { byte in
                byte.bitPattern != 0x3A && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            guard let colon = input.next(), colon.bitPattern == 0x3A else {
                throw .missingColon
            }
            guard !nameText.isEmpty else { throw .emptyName }
            guard let last = nameText.utf8.last, last != 0x20, last != 0x09 else {
                throw .whitespaceBeforeColon
            }

            let mark = input.checkpoint
            if let text = Scanning.trimmedText(&input), !Scanning.isContinued(&input) {
                return IETF.RFC.`9110`.Field(name: try Self.name(nameText), value: IETF.RFC.`9110`.Field.Value(unchecked: text))
            }
            input.seek(to: mark)

            var value = Scanning.trimmedLine(&input)
            try fold(&input, into: &value)

            let name = try Self.name(nameText)
            guard !value.contains(where: { Scanning.isForbidden($0.bitPattern) }) else { throw .value(Scanning.text(value)) }
            return IETF.RFC.`9110`.Field(name: name, value: IETF.RFC.`9110`.Field.Value(received: value))
        }

        private static func name(_ text: String) throws(Failure) -> IETF.RFC.`9110`.Field.Name {
            do throws(IETF.RFC.`9110`.Field.Name.Error) {
                return try IETF.RFC.`9110`.Field.Name(text)
            } catch {
                throw .name(error)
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

                guard let byte = input.next(),
                    byte.bitPattern == 0x20 || byte.bitPattern == 0x09
                else {
                    input.seek(to: mark)
                    return
                }

                switch policy {
                case .rejected:
                    throw .obsoleteLineFolding

                case .space:
                    value.append(Scanning.space)
                    value.append(contentsOf: Scanning.trimmedLine(&input))

                case .discard:
                    _ = Scanning.line(&input)
                }
            }
        }
    }

    extension IETF.RFC.`9112`.Field.Coder: Swift.Equatable where Input: Swift.Equatable, Buffer: Swift.Equatable {}
    extension IETF.RFC.`9112`.Field.Coder: Swift.Hashable where Input: Swift.Hashable, Buffer: Swift.Hashable {}
#endif
