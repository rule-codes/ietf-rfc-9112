#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Request.Line {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never>, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public init() {}
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Request.Line.Coder {

        public typealias Output = IETF.RFC.`9112`.Request.Line

        public typealias Failure = IETF.RFC.`9112`.Request.Line.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
            let methodToken = Scanning.take(&input) { byte in
                byte.bitPattern != 0x20 && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            guard !methodToken.isEmpty else { throw .emptyMethod }
            guard let separator = input.next(), separator == Scanning.space else {
                throw .expectedSpace
            }

            let text = Scanning.text(methodToken)
            guard let method = IETF.RFC.`9110`.Method(rawValue: text) else { throw .invalidMethod(text) }

            let target: IETF.RFC.`9112`.Request.Target
            do throws(IETF.RFC.`9112`.Request.Target.Failure) {
                target = try IETF.RFC.`9112`.Request.Target.Coder<Input, Buffer>(method: method).parse(&input)
            } catch {
                throw .target(error)
            }

            guard let space = input.next(), space == Scanning.space else { throw .expectedSpace }

            do throws(IETF.RFC.`9112`.Version.Error) {
                return Output(
                    method: method,
                    target: target,
                    version: try IETF.RFC.`9112`.Version.Coder<Input, Buffer>().parse(&input)
                )
            } catch {
                throw .version(error)
            }
        }

        public borrowing func serialize(_ output: Output, into buffer: inout Buffer) throws(Failure) {
            Scanning.append(output.method.description, to: &buffer)
            buffer.append(Scanning.space)

            do throws(IETF.RFC.`9112`.Request.Target.Failure) {
                try IETF.RFC.`9112`.Request.Target.Coder<Input, Buffer>(method: output.method)
                    .serialize(output.target, into: &buffer)
            } catch {
                throw .target(error)
            }

            buffer.append(Scanning.space)

            do throws(IETF.RFC.`9112`.Version.Error) {
                try IETF.RFC.`9112`.Version.Coder<Input, Buffer>().serialize(output.version, into: &buffer)
            } catch {
                throw .version(error)
            }
        }
    }
#endif
