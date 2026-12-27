#if Coder
    import Byte
    import Cardinal
    import Testing

    @testable import IETF_RFC_9112

    @Suite
    struct `IETF.RFC.9112.Message.Frame.Section Tests` {

        private typealias Section = IETF.RFC.`9112`.Message.Frame.Section

        private static let limits = IETF.RFC.`9112`.Message.Limits.default

        private static let bound: Section.Bound = (Cardinal(UInt(Int.max - 1)), .cut)

        @Test
        func `the length of a line and of a section is exact at the largest index`() throws {
            var line = Section()
            line.index = .max
            #expect(throws: IETF.RFC.`9112`.Message.Error.cut) {
                try line.bytes(of: [Byte]().span, first: Self.bound, rest: Self.bound, limits: Self.limits)
            }
            line.lineStart = 1
            #expect(try line.bytes(of: [Byte]().span, first: Self.bound, rest: Self.bound, limits: Self.limits) == nil)

            var section = Section()
            section.index = .max
            #expect(throws: IETF.RFC.`9112`.Message.Error.cut) {
                try section.bytes(of: [Byte]().span, first: nil, rest: Self.bound, limits: Self.limits)
            }
            section.firstEnd = 1
            #expect(try section.bytes(of: [Byte]().span, first: nil, rest: Self.bound, limits: Self.limits) == nil)
        }
    }
#endif
