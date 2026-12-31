#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Request.Line {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public let targets: IETF.RFC.`9112`.Request.Target.Policy

            public init(targets: IETF.RFC.`9112`.Request.Target.Policy = .rejected) {
                self.targets = targets
            }
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Request.Line.Coder where Input: ~Copyable & ~Escapable {

        public typealias Output = IETF.RFC.`9112`.Request.Line

        public typealias Failure = IETF.RFC.`9112`.Request.Line.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
            let text = Scanning.takeText(&input) { byte in
                byte.bitPattern != 0x20 && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            guard !text.isEmpty else { throw .emptyMethod }
            guard let separator = input.next(), separator == Scanning.space else {
                throw .expectedSpace
            }

            guard let method = IETF.RFC.`9110`.Method(rawValue: text) else { throw .invalidMethod(text) }

            let token = Scanning.takeText(&input) { byte in
                byte.bitPattern != 0x20 && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            let read: (target: IETF.RFC.`9112`.Request.Target, received: String?)
            do throws(IETF.RFC.`9112`.Request.Target.Failure) {
                read = try IETF.RFC.`9112`.Request.Target.Coder<Input, Buffer>(method: method, policy: targets).read(token)
            } catch {
                throw .target(error)
            }

            guard let space = input.next(), space == Scanning.space else { throw .expectedSpace }

            do throws(IETF.RFC.`9112`.Version.Error) {
                return Output(
                    method: method,
                    target: read.target,
                    version: try IETF.RFC.`9112`.Version.Coder<Input, Buffer>().parse(&input),
                    received: read.received
                )
            } catch {
                throw .version(error)
            }
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(Failure) {
            try Self.write(output, into: &buffer)
        }

        static func write(_ output: Output, into buffer: inout Buffer) throws(Failure) {
            let target: String
            do throws(IETF.RFC.`9112`.Request.Target.Failure) {
                target = try output.target.written()
            } catch {
                throw .target(error)
            }
            Scanning.append(output.method.description, to: &buffer)
            buffer.append(Scanning.space)
            Scanning.append(target, to: &buffer)
            buffer.append(Scanning.space)
            Scanning.append(IETF.RFC.`9112`.Version.text(output.version), to: &buffer)
        }
    }

    extension IETF.RFC.`9112`.Request.Line.Coder: Swift.Equatable where Input: Swift.Equatable, Buffer: Swift.Equatable {}
    extension IETF.RFC.`9112`.Request.Line.Coder: Swift.Hashable where Input: Swift.Hashable, Buffer: Swift.Hashable {}
#endif
