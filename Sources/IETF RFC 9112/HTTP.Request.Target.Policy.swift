extension IETF.RFC.`9112`.Request.Target {
    @frozen public enum Policy: Equatable, Hashable {
        case rejected
        case encoded
    }
}
