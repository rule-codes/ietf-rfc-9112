#if Coder
    import Byte
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang) struct `Llhttp Tests` {
        static var listed: [String] {
            Llhttp.differences.values.flatMap { $0 }
        }

        @Test
        func `every strict case is answered as llhttp answers it, or is listed as a difference`() throws {
            let strict = try Llhttp.cases().filter { !$0.isLenient }
            var differences: Set<String> = []
            for item in strict where !item.agrees(piece: item.input.count) || !item.agrees(piece: 1) {
                differences.insert(item.id)
            }
            #expect(differences.subtracting(Self.listed).sorted() == [])
            #expect(Set(Self.listed).subtracting(differences).sorted() == [])
            #expect(try Llhttp.files().count == 23)
            #expect(strict.count == 247)
        }

        @Test
        func `each difference is listed once, under a reason`() {
            #expect(Self.listed.count == Set(Self.listed).count)
            #expect(Set(Llhttp.differences.keys) == Set(Llhttp.Reason.allCases))
        }

        @Test
        func `what is refused at the end of a head is refused`() throws {
            let listed = Set(Llhttp.differences[.endOfHead, default: []])
            let cases = try Llhttp.cases().filter { listed.contains($0.id) }
            #expect(cases.count == listed.count)
            for item in cases {
                let completed = Llhttp.Case(
                    id: item.id,
                    type: item.type,
                    skipsBody: item.skipsBody,
                    input: item.input + [Byte](utf8: "\r\n\r\n"),
                    log: item.log
                )
                #expect(completed.actual(piece: completed.input.count).isRefused, "\(item.id)")
            }
        }

        @Test
        func `the lenient cases are listed, and their behaviour is not copied`() throws {
            #expect(try Llhttp.cases().filter(\.isLenient).map(\.id) == Llhttp.lenient)
        }
    }
#endif
