extension IETF.RFC.`9112`.Field.ObsFold {

    @frozen public enum Policy: Equatable, Hashable {

        case reject

        case space

        case discard
    }
}
