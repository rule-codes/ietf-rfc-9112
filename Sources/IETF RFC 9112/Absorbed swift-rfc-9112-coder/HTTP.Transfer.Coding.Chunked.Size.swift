#if Coder
    public import Cardinal

    extension IETF.RFC.`9112`.Transfer.Coding.Chunked {

        @frozen public struct Size: Equatable, Hashable, Sendable {

            public let count: Cardinal

            public init?(_ count: Cardinal) {
                guard count > .zero else { return nil }
                self.count = count
            }

            private init(positive count: Cardinal) {
                self.count = count
            }
        }
    }

    extension IETF.RFC.`9112`.Transfer.Coding.Chunked.Size {

        public static var `default`: Self { Self(positive: 8_192) }
    }
#endif
