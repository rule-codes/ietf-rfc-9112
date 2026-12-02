extension IETF.RFC.`9112` {
    public enum Field {}
}

extension IETF.RFC.`9112`.Field {

    public enum ObsFold {}
}

extension IETF.RFC.`9112`.Field.ObsFold {

    public enum Policy: Equatable, Hashable {

        case reject

        case space

        case discard
    }
}
