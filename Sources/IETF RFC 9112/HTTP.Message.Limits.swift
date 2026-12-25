public import Cardinal
import Product_Macro

extension IETF.RFC.`9112`.Message {

    @Memberwise
    @frozen public struct Limits: Equatable, Hashable {

        public var startLine: Cardinal

        public var fieldSection: Cardinal

        public var chunkLine: Cardinal

        public var trailerSection: Cardinal

        public var informational: Cardinal

        public var fieldName: Cardinal

        public var fieldValue: Cardinal

        public var fields: Cardinal

        public var requestTarget: Cardinal
    }
}

extension IETF.RFC.`9112`.Message.Limits {

    public static var `default`: Self {
        Self(
            startLine: 8_000,
            fieldSection: 65_536,
            chunkLine: 8_192,
            trailerSection: 65_536,
            informational: 16,
            fieldName: 65_536,
            fieldValue: 65_536,
            fields: 65_536,
            requestTarget: 65_536
        )
    }
}
