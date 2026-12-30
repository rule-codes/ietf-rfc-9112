#if Coder
    public import Byte
    import Cardinal
    public import Coder
    public import Cursor
    import Parser
    public import IETF_RFC_9110
    import Serializer
    import Standard_Library_Extensions

    extension IETF.RFC.`9112`.Transfer.Coding.Chunked {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never>, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public let size: IETF.RFC.`9112`.Transfer.Coding.Chunked.Size

            public init(size: IETF.RFC.`9112`.Transfer.Coding.Chunked.Size = .default) {
                self.size = size
            }
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder {

        public typealias Output = IETF.RFC.`9112`.Transfer.Coding.Chunked.Result

        public typealias Failure = IETF.RFC.`9112`.Transfer.Coding.Chunked.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
            var data: [Byte] = []
            var extensions: [[IETF.RFC.`9112`.Transfer.Coding.Chunked.Extension]] = []
            var trailers: [IETF.RFC.`9110`.Field] = []

            while true {
                let header = Scanning.line(&input)
                guard Scanning.crlfTerminator(&input) else { throw .missingCRLF }
                guard let count = Scanning.chunkSize(header.span) else { throw .invalidChunkSize }

                let chunkExtensions = IETF.RFC.`9112`.Transfer.Coding.Chunked.Extension.list(
                    in: Scanning.text(Array(header.drop { $0.bitPattern != 0x3B }.dropFirst()))
                )

                guard count > 0 else {
                    if !chunkExtensions.isEmpty { extensions.append(chunkExtensions) }

                    while true {
                        let line = Scanning.line(&input)
                        guard Scanning.terminator(&input) else { throw .invalidFormat }
                        guard !line.isEmpty else {
                            return Output(data: data, extensions: extensions, trailers: trailers)
                        }
                        trailers.append(try Self.trailer(line))
                    }
                }

                extensions.append(chunkExtensions)

                for _ in 0..<count {
                    guard let byte = input.next() else { throw .incompleteChunk }
                    data.append(byte)
                }
                guard Scanning.crlfTerminator(&input) else { throw .missingCRLF }
            }
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(Failure) {
            var extensions = output.extensions[...]
            try output.data.forEach(maximum: size.count) { chunk throws(Failure) in
                try Self.append(chunk, extensions: extensions.popFirst() ?? [], to: &buffer)
            }

            try serialize(last: output.trailers, into: &buffer)
        }

        public borrowing func serialize(chunk data: [Byte], into buffer: inout Buffer) throws(Failure) {
            guard !data.isEmpty else { return }
            try Self.append(data[...], extensions: [], to: &buffer)
        }

        public borrowing func serialize(
            last trailers: some Swift.Sequence<IETF.RFC.`9110`.Field>,
            into buffer: inout Buffer
        ) throws(Failure) {
            Scanning.append("0", to: &buffer)
            buffer.append(contentsOf: Scanning.crlf)

            for trailer in trailers {
                do throws(IETF.RFC.`9112`.Field.Error) {
                    try IETF.RFC.`9112`.Field.Coder<Input, Buffer>().serialize(trailer, into: &buffer)
                } catch {
                    throw .invalidTrailer
                }
                buffer.append(contentsOf: Scanning.crlf)
            }

            buffer.append(contentsOf: Scanning.crlf)
        }

        private static func append(
            _ data: ArraySlice<Byte>,
            extensions: [IETF.RFC.`9112`.Transfer.Coding.Chunked.Extension],
            to buffer: inout Buffer
        ) throws(Failure) {
            Scanning.append(String(data.count, radix: 16), to: &buffer)
            for element in extensions {
                let text = element.text
                guard !text.utf8.contains(where: Scanning.isForbidden) else { throw .invalidExtension }
                Scanning.append(text, to: &buffer)
            }
            buffer.append(contentsOf: Scanning.crlf)
            buffer.append(contentsOf: data)
            buffer.append(contentsOf: Scanning.crlf)
        }

        private static func trailer(_ line: [Byte]) throws(Failure) -> IETF.RFC.`9110`.Field {
            var input = ArraySlice(line)
            do throws(IETF.RFC.`9112`.Field.Error) {
                return try IETF.RFC.`9112`.Field.coder.parse(&input)
            } catch {
                throw .invalidTrailer
            }
        }
    }

    extension IETF.RFC.`9112`.Transfer.Coding.Chunked.Result {

        public static var coder: IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder<ArraySlice<Byte>, [Byte]> {
            IETF.RFC.`9112`.Transfer.Coding.Chunked.coder
        }
    }

    extension IETF.RFC.`9112`.Transfer.Coding.Chunked.Extension {

        public var text: String {
            guard let value else { return ";\(name)" }

            if value.contains(where: { $0 == ";" || $0.isWhitespace }) {
                return ";\(name)=\"\(value)\""
            }
            return ";\(name)=\(value)"
        }

        static func list(in text: String) -> [Self] {
            var elements: [Self] = []

            for part in text.split(separator: ";", omittingEmptySubsequences: true) {
                let trimmed = String(part.trimming([" ", "\t"]))

                guard trimmed.contains("=") else {
                    elements.append(Self(name: trimmed))
                    continue
                }

                let components = trimmed.split(separator: "=", maxSplits: 1)
                guard components.count == 2 else { continue }

                let name = String(components[0].trimming([" ", "\t"]))
                var value = String(components[1].trimming([" ", "\t"]))
                if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count > 1 {
                    value = String(value.dropFirst().dropLast())
                }
                elements.append(Self(name: name, value: value))
            }

            return elements
        }
    }

    extension IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder: Swift.Equatable where Input: Swift.Equatable, Buffer: Swift.Equatable {}
    extension IETF.RFC.`9112`.Transfer.Coding.Chunked.Coder: Swift.Hashable where Input: Swift.Hashable, Buffer: Swift.Hashable {}
#endif
