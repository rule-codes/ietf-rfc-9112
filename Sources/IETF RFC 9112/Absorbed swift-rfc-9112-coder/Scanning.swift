#if Coder
    import Byte
    import Cursor

    enum Scanning {}

    extension Scanning {

        static let crlf: [Byte] = [Byte(bitPattern: 0x0D), Byte(bitPattern: 0x0A)]

        static func isForbidden(_ octet: UInt8) -> Bool {
            octet == 0x0D || octet == 0x0A || octet == 0x00
        }

        static let space = Byte(bitPattern: 0x20)

        static func isHexadecimal(_ octet: UInt8) -> Bool {
            switch octet {
            case 0x30...0x39, 0x41...0x46, 0x61...0x66: true
            default: false
            }
        }

        static func chunkSize(_ line: [Byte]) -> Int? {
            var digits = line.prefix { $0.bitPattern != 0x3B }.map(\.bitPattern)
            if digits.count < line.count {
                while digits.last == 0x20 || digits.last == 0x09 { digits.removeLast() }
            }
            guard !digits.isEmpty, digits.allSatisfy(isHexadecimal) else { return nil }
            return Int(String(decoding: digits, as: UTF8.self), radix: 16)
        }

        static func take<Input: Cursor.`Protocol`<Byte, Never>>(
            _ input: inout Input,
            while predicate: (Byte) -> Bool
        ) -> [Byte] {
            var bytes: [Byte] = []
            while true {
                let mark = input.checkpoint
                guard let byte = input.next(), predicate(byte) else {
                    input.seek(to: mark)
                    return bytes
                }
                bytes.append(byte)
            }
        }

        static func line<Input: Cursor.`Protocol`<Byte, Never>>(_ input: inout Input) -> [Byte] {
            take(&input) { $0.bitPattern != 0x0D && $0.bitPattern != 0x0A }
        }

        static func terminator<Input: Cursor.`Protocol`<Byte, Never>>(_ input: inout Input) -> Bool {
            let mark = input.checkpoint
            guard let first = input.next() else { return false }

            if first.bitPattern == 0x0A { return true }

            guard first.bitPattern == 0x0D else {
                input.seek(to: mark)
                return false
            }

            guard let second = input.next(), second.bitPattern == 0x0A else {
                input.seek(to: mark)
                return false
            }
            return true
        }

        static func crlfTerminator<Input: Cursor.`Protocol`<Byte, Never>>(_ input: inout Input) -> Bool {
            let mark = input.checkpoint
            guard input.next()?.bitPattern == 0x0D, input.next()?.bitPattern == 0x0A else {
                input.seek(to: mark)
                return false
            }
            return true
        }

        static func text(_ bytes: [Byte]) -> String {
            String(decoding: bytes, as: UTF8.self)
        }

        static func append<Buffer: RangeReplaceableCollection<Byte>>(_ text: String, to buffer: inout Buffer) {
            buffer.append(contentsOf: text.utf8.lazy.map(Byte.init(bitPattern:)))
        }

        static func trimmed(_ bytes: [Byte]) -> ArraySlice<Byte> {
            let isWhitespace: (Byte) -> Bool = { $0.bitPattern == 0x20 || $0.bitPattern == 0x09 }
            guard
                let first = bytes.firstIndex(where: { !isWhitespace($0) }),
                let last = bytes.lastIndex(where: { !isWhitespace($0) })
            else { return [] }
            return bytes[first...last]
        }

        static func trimmed(_ text: String) -> String {
            var slice = Substring(text)
            while let first = slice.first, first == " " || first == "\t" {
                slice = slice.dropFirst()
            }
            while let last = slice.last, last == " " || last == "\t" {
                slice = slice.dropLast()
            }
            return String(slice)
        }
    }
#endif
