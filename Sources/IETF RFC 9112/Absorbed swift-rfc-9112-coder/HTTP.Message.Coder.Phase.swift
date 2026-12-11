#if Coder
    import Cardinal

    extension IETF.RFC.`9112`.Message.Coder {

        @frozen public enum Phase: Equatable, Hashable {

            case head

            case body
        }
    }

    extension IETF.RFC.`9112`.Message.Coder.Phase {

        func budget(under limits: IETF.RFC.`9112`.Message.Coder.Limits) -> Cardinal {
            switch self {
            case .head: limits.headSection
            case .body: limits.body
            }
        }

        func overrun(of budget: Cardinal) -> IETF.RFC.`9112`.Message.Coder.Error {
            switch self {
            case .head: .headSectionTooLong(limit: budget)
            case .body: .bodyTooLong(limit: budget)
            }
        }
    }
#endif
