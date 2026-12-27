#if Coder
    import Byte
    import Testing

    @testable import IETF_RFC_9112

    @Suite
    struct `Scanning Tests` {

        @Test
        func `a chunk size is the hexadecimal number before its extensions, at every edge`() {
            var generator = SystemRandomNumberGenerator()
            var sizes = [0, 1, .max, .max - 1]
            for _ in 0..<100 { sizes.append(Int.random(in: 0...Int.max, using: &generator)) }
            for size in sizes {
                for digits in [String(size, radix: 16), String(size, radix: 16, uppercase: true), "00" + String(size, radix: 16)] {
                    for rest in ["", ";", ";a=b", " \t;a"] {
                        #expect(Scanning.chunkSize(bytes(digits + rest).span) == size, "\(digits)\(rest)")
                    }
                    #expect(Scanning.chunkSize(bytes(digits + " ").span) == nil)
                    #expect(Scanning.chunkSize(bytes(" " + digits).span) == nil)
                }
            }
        }

        @Test(arguments: ["", ";", " ;", "8000000000000000", "ffffffffffffffff", "10000000000000000", "g", "1 2;", "-1", "+1", "0x1"])
        func `a line without a size that Int holds has none`(line: String) {
            #expect(Scanning.chunkSize(bytes(line).span) == nil)
        }

        @Test
        func `an octet is a hexadecimal digit exactly where the standard library reads one`() {
            for octet in UInt8.min...UInt8.max {
                let expected = octet < 0x80 ? Character(Unicode.Scalar(octet)).hexDigitValue : nil
                #expect(Scanning.hexadecimal(octet) == expected, "\(octet)")
            }
        }
    }
#endif
