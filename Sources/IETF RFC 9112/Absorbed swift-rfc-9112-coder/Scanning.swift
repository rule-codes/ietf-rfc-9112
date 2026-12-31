#if Coder
    import Byte
    import Cursor
    import IETF_RFC_9110

    enum Scanning {}

    extension Scanning {

        static let crlf: [Byte] = [Byte(bitPattern: 0x0D), Byte(bitPattern: 0x0A)]

        static func isForbidden(_ octet: UInt8) -> Bool {
            octet == 0x0D || octet == 0x0A || octet == 0x00
        }

        static let space = Byte(bitPattern: 0x20)

        static func hexadecimal(_ octet: UInt8) -> Int? {
            switch octet {
            case 0x30...0x39: Int(octet) - 0x30
            case 0x41...0x46: Int(octet) - 0x37
            case 0x61...0x66: Int(octet) - 0x57
            default: nil
            }
        }

        static func chunkSize(_ line: Span<Byte>) -> Int? {
            var size: Int?
            var blank = false
            for index in line.indices {
                let byte = line[index]
                if byte.bitPattern == 0x3B { return size }
                if isWhitespace(byte) {
                    blank = true
                    continue
                }
                guard !blank, let digit = hexadecimal(byte.bitPattern) else { return nil }
                let (shifted, overflow) = (size ?? 0).multipliedReportingOverflow(by: 16)
                guard !overflow else { return nil }
                size = shifted | digit
            }
            return blank ? nil : size
        }

        static func isChunkExtension(_ line: Span<Byte>) -> Bool {
            var start = 0
            while start < line.count, line[start].bitPattern != 0x3B { start += 1 }
            guard start < line.count else { return true }
            var bytes: [Byte] = []
            bytes.reserveCapacity(line.count - start)
            for index in start..<line.count { bytes.append(line[index]) }
            var input = bytes[...]
            while !input.isEmpty {
                input = input.drop(while: isWhitespace)
                guard input.popFirst()?.bitPattern == 0x3B else { return false }
                input = input.drop(while: isWhitespace)
                do throws(IETF.RFC.`9110`.Token.Error) {
                    _ = try IETF.RFC.`9110`.Token.Coder<ArraySlice<Byte>, [Byte]>().parse(&input)
                } catch {
                    return false
                }
                var value = input.drop(while: isWhitespace)
                guard value.popFirst()?.bitPattern == 0x3D else { continue }
                input = value.drop(while: isWhitespace)
                do throws(IETF.RFC.`9110`.Parameter.Error) {
                    _ = try IETF.RFC.`9110`.Parameter.Octets<ArraySlice<Byte>, [Byte]>().parse(&input)
                } catch {
                    return false
                }
            }
            return true
        }

        static func take<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(
            _ input: inout Input,
            while predicate: (Byte) -> Bool
        ) -> [Byte] {
            let count = count(&input, while: predicate)
            var bytes: [Byte] = []
            bytes.reserveCapacity(count)
            while bytes.count < count, let byte = input.next() { bytes.append(byte) }
            return bytes
        }

        static func takeText<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(
            _ input: inout Input,
            while predicate: (Byte) -> Bool
        ) -> String {
            let count = count(&input, while: predicate)
            return takeText(&input, count: count)
        }

        private static func takeText<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(_ input: inout Input, count: Int) -> String {
            String(unsafeUninitializedCapacity: count) { buffer in
                var index = 0
                while index < count, let byte = input.next() {
                    unsafe buffer[index] = byte.bitPattern
                    index += 1
                }
                return index
            }
        }

        private static func count<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(
            _ input: inout Input,
            while predicate: (Byte) -> Bool
        ) -> Int {
            let mark = input.checkpoint
            var count = 0
            while let byte = input.next(), predicate(byte) { count += 1 }
            input.seek(to: mark)
            return count
        }

        static func line<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(_ input: inout Input) -> [Byte] {
            take(&input) { $0.bitPattern != 0x0D && $0.bitPattern != 0x0A }
        }

        static func terminator<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(_ input: inout Input) -> Bool {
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

        static func crlfTerminator<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(_ input: inout Input) -> Bool {
            input.next()?.bitPattern == 0x0D && input.next()?.bitPattern == 0x0A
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

        static func trimmedText<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(_ input: inout Input) -> String? {
            var mark = input.checkpoint
            while let byte = input.next(), isWhitespace(byte) { mark = input.checkpoint }
            input.seek(to: mark)
            var length = 0
            var count = 0
            while let byte = input.next(), byte.bitPattern != 0x0D, byte.bitPattern != 0x0A {
                guard byte.bitPattern != 0x00, byte.bitPattern < 0x80 else { return nil }
                length += 1
                if !isWhitespace(byte) { count = length }
            }
            input.seek(to: mark)
            let text = takeText(&input, count: count)
            for _ in count..<length { _ = input.next() }
            return text
        }

        static func isContinued<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(_ input: inout Input) -> Bool {
            let mark = input.checkpoint
            let isContinued = terminator(&input) && input.next().map(isWhitespace) == true
            input.seek(to: mark)
            return isContinued
        }

        static func trimmedLine<Input: Cursor.`Protocol`<Byte, Never> & ~Copyable & ~Escapable>(_ input: inout Input) -> [Byte] {
            var mark = input.checkpoint
            while let byte = input.next(), isWhitespace(byte) { mark = input.checkpoint }
            input.seek(to: mark)
            var bytes = line(&input)
            while let last = bytes.last, isWhitespace(last) { bytes.removeLast() }
            return bytes
        }
    }
#endif
