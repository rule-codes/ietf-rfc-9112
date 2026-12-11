extension IETF.RFC.`9112`.Transfer.Encoding {
    @usableFromInline enum Storage: Equatable, Hashable {
        case single(String)
        case list([IETF.RFC.`9112`.Transfer.Encoding])
    }
}
