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

        static func chunkSize(_ line: Span<Byte>) -> Int? {
            var end = 0
            while end < line.count, line[end].bitPattern != 0x3B { end += 1 }
            if end < line.count {
                while end > 0, line[end - 1].bitPattern == 0x20 || line[end - 1].bitPattern == 0x09 { end -= 1 }
            }
            guard end > 0 else { return nil }
            var size = 0
            for index in 0..<end {
                let octet = line[index].bitPattern
                guard isHexadecimal(octet) else { return nil }
                let digit = octet <= 0x39 ? octet - 0x30 : (octet | 0x20) - 0x61 + 10
                let (shifted, shiftedPast) = size.multipliedReportingOverflow(by: 16)
                let (next, addedPast) = shifted.addingReportingOverflow(Int(digit))
                guard !shiftedPast, !addedPast else { return nil }
                size = next
            }
            return size
        }

        static func take<Input: Cursor.`Protocol`<Byte, Never>>(
            _ input: inout Input,
            while predicate: (Byte) -> Bool
        ) -> [Byte] {
            let count = count(&input, while: predicate)
            var bytes: [Byte] = []
            bytes.reserveCapacity(count)
            for _ in 0..<count {
                guard let byte = input.next() else { break }
                bytes.append(byte)
            }
            return bytes
        }

        static func takeText<Input: Cursor.`Protocol`<Byte, Never>>(
            _ input: inout Input,
            while predicate: (Byte) -> Bool
        ) -> String {
            let count = count(&input, while: predicate)
            return String(unsafeUninitializedCapacity: count) { buffer in
                var index = 0
                while index < count, let byte = input.next() {
                    unsafe buffer[index] = byte.bitPattern
                    index += 1
                }
                return index
            }
        }

        private static func count<Input: Cursor.`Protocol`<Byte, Never>>(
            _ input: inout Input,
            while predicate: (Byte) -> Bool
        ) -> Int {
            let mark = input.checkpoint
            var count = 0
            while let byte = input.next(), predicate(byte) { count += 1 }
            input.seek(to: mark)
            return count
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

        static func isWhitespace(_ byte: Byte) -> Bool {
            byte.bitPattern == 0x20 || byte.bitPattern == 0x09
        }

        static func trim(_ bytes: inout [Byte]) {
            while let last = bytes.last, isWhitespace(last) { bytes.removeLast() }
            let leading = bytes.prefix(while: isWhitespace).count
            if leading > 0 { bytes.removeFirst(leading) }
        }

        static func trimmed(_ bytes: [Byte]) -> ArraySlice<Byte> {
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
