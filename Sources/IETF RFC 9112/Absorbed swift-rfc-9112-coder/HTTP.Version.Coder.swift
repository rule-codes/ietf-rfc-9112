#if Coder
    public import Byte
    public import Coder
    public import Cursor
    import Parser
    public import IETF_RFC_9110
    import Serializer

    extension IETF.RFC.`9112`.Version {

        @frozen public struct Coder<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable, Buffer: RangeReplaceableCollection<Byte>>: Coding {

            public init() {}
        }

        public static var coder: Coder<ArraySlice<Byte>, [Byte]> { .init() }
    }

    extension IETF.RFC.`9112`.Version.Coder where Input: ~Copyable & ~Escapable {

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
            Scanning.append(IETF.RFC.`9112`.Version.text(output), to: &buffer)
        }
    }

    extension IETF.RFC.`9112`.Version {

        static func text(_ version: IETF.RFC.`9110`.Version) -> String {
            "HTTP/\(version.major).\(version.minor)"
        }

        static func number(_ text: String) throws(Error) -> IETF.RFC.`9110`.Version {
            if let version = plain(text) { return version }

            let parts = text.split(separator: "/", omittingEmptySubsequences: false)
            guard parts.count == 2 else { throw .format(text) }
            guard parts[0] == "HTTP" else { throw .name(String(parts[0])) }

            throw .number(String(parts[1]))
        }

        private static func plain(_ text: String) -> IETF.RFC.`9110`.Version? {
            var units = text.utf8.makeIterator()
            for expected in "HTTP/".utf8 {
                guard units.next() == expected else { return nil }
            }
            guard
                let major = digit(units.next()),
                units.next() == 0x2E,
                let minor = digit(units.next()),
                units.next() == nil
            else { return nil }
            return IETF.RFC.`9110`.Version(major: major, minor: minor)
        }

        private static func digit(_ unit: UInt8?) -> IETF.RFC.`9110`.Version.Digit? {
            unit.flatMap { IETF.RFC.`9110`.Version.Digit(rawValue: UInt($0 ^ 0x30)) }
        }
    }

    extension IETF.RFC.`9112`.Version.Coder: Swift.Equatable where Input: Swift.Equatable, Buffer: Swift.Equatable {}
    extension IETF.RFC.`9112`.Version.Coder: Swift.Hashable where Input: Swift.Hashable, Buffer: Swift.Hashable {}
#endif
