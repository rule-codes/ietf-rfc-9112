#if Coder
    public import Cardinal

    extension IETF.RFC.`9112`.Message.Coder {

        @frozen public struct Limits: Equatable, Hashable {

            public var startLine: Cardinal

            public var fieldSection: Cardinal

            public var body: Cardinal

            public init(startLine: Cardinal, fieldSection: Cardinal, body: Cardinal) {
                self.startLine = startLine
                self.fieldSection = fieldSection
                self.body = body
            }
        }
    }

    extension IETF.RFC.`9112`.Message.Coder.Limits {

        public var headSection: Cardinal { startLine + fieldSection }

        public static var `default`: Self {
            Self(
                startLine: 8_000,
                fieldSection: 65_536,
                body: 16_777_216
            )
        }
    }
#endif
