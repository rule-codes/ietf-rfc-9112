#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    public import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Version {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never>, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public init() {}
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Version.Coder {

        public typealias Output = IETF.RFC.`9110`.Version

        public typealias Failure = IETF.RFC.`9112`.Version.Error

        public borrowing func parse(_ input: inout Input) throws(Failure) -> IETF.RFC.`9110`.Version {
            let token = Scanning.takeText(&input) { byte in
                byte.bitPattern != 0x20 && byte.bitPattern != 0x0D && byte.bitPattern != 0x0A
            }
            return try IETF.RFC.`9112`.Version.number(token)
        }

        public borrowing func serialize(
            _ output: IETF.RFC.`9110`.Version,
            into buffer: inout Buffer
        ) throws(Failure) {
            Scanning.append("HTTP/\(output.major).\(output.minor)", to: &buffer)
        }
    }

    extension IETF.RFC.`9112`.Version {

        static func number(_ text: String) throws(Error) -> IETF.RFC.`9110`.Version {
            if let version = plain(text) { return version }

            let parts = text.split(separator: "/", omittingEmptySubsequences: false)
            guard parts.count == 2 else { throw .format(text) }
            guard parts[0] == "HTTP" else { throw .name(String(parts[0])) }

            let components = parts[1].split(separator: ".", omittingEmptySubsequences: false)
            guard components.count == 2,
                components[0].count == 1,
                components[1].count == 1,
                let major = UInt(components[0]),
                let minor = UInt(components[1])
            else {
                throw .number(String(parts[1]))
            }

            do throws(IETF.RFC.`9110`.Version.Error) {
                return try IETF.RFC.`9110`.Version(major: major, minor: minor)
            } catch {
                throw .number(String(parts[1]))
            }
        }

        private static func plain(_ text: String) -> IETF.RFC.`9110`.Version? {
            var units = text.utf8.makeIterator()
            for expected in "HTTP/".utf8 {
                guard units.next() == expected else { return nil }
            }
            guard
                let major = units.next(), (0x30...0x39).contains(major),
                units.next() == 0x2E,
                let minor = units.next(), (0x30...0x39).contains(minor),
                units.next() == nil
            else { return nil }
            do throws(IETF.RFC.`9110`.Version.Error) {
                return try IETF.RFC.`9110`.Version(major: UInt(major - 0x30), minor: UInt(minor - 0x30))
            } catch {
                return nil
            }
        }
    }
#endif
