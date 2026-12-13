extension IETF.RFC.`9112`.Field.ObsFold {

    @frozen public enum Policy: Equatable, Hashable {

        case rejected

        case space

        case discard
    }
}
