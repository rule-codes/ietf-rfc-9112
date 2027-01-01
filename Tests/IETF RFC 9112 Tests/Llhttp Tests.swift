#if Coder
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang) struct `Llhttp Tests` {
        @Test
        func `every strict case is answered as llhttp answers it, but where the package differs on purpose`() throws {
            let strict = try Llhttp.cases().filter { !$0.isLenient }
            var differences: [Llhttp.Difference: Int] = [:]
            var unexplained: [String] = []
            for item in strict where !item.agrees(piece: item.input.count) || !item.agrees(piece: 1) {
                if let difference = Llhttp.Difference(item) {
                    differences[difference, default: 0] += 1
                } else {
                    unexplained.append(item.id)
                }
            }
            #expect(unexplained == [])
            #expect(
                differences == [
                    .prefaceOfHTTP2: 1, .otherProtocol: 5, .otherVersion: 2, .fragment: 9, .characterOfTarget: 2,
                    .zoneIdentifier: 2, .controlInValue: 2, .connectContent: 1, .skippedBody: 1, .emptyLineBeforeStatus: 4,
                    .anyMethod: 2, .bareLineFeed: 6, .endOfHead: 11,
                ]
            )
            #expect(strict.count == 247)
        }

        @Test
        func `every file and every lenient case is found`() throws {
            #expect(try Llhttp.files().count == 23)
            #expect(try Llhttp.cases().filter(\.isLenient).count == 40)
        }
    }
#endif
