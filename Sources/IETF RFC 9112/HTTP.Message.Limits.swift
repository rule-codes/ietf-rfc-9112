public import Cardinal

extension IETF.RFC.`9112`.Message {

    @frozen public struct Limits: Equatable, Hashable, Sendable {

        public var startLine: Cardinal

        public var fieldSection: Cardinal

        public var chunkLine: Cardinal

        public var trailerSection: Cardinal

        public var informational: Cardinal

        public init(
            startLine: Cardinal,
            fieldSection: Cardinal,
            chunkLine: Cardinal,
            trailerSection: Cardinal,
            informational: Cardinal
        ) {
            self.startLine = startLine
            self.fieldSection = fieldSection
            self.chunkLine = chunkLine
            self.trailerSection = trailerSection
            self.informational = informational
        }
    }
}

extension IETF.RFC.`9112`.Message.Limits {

    public static var `default`: Self {
        Self(
            startLine: 8_000,
            fieldSection: 65_536,
            chunkLine: 8_192,
            trailerSection: 65_536,
            informational: 16
        )
    }
}
