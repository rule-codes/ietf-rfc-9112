#if Coder
    import Byte
    import Coder
    import Cursor
    import IETF_RFC_9112
    import Testing

    @Suite
    struct `HTTP.Request.Target Tests` {

        @Test(arguments: ["/greeting?name=Ada", "http://example.org/greeting", "example.org:443", "*"])
        func `each form of target is read back from its semantic target`(line: String) throws {
            var input = bytes(line)[...]
            let target = try IETF.RFC.`9112`.Request.Target.coder.parse(&input)

            let restored = try IETF.RFC.`9112`.Request.Target(target.semantic)

            #expect(restored == target)
        }
    }
#endif
