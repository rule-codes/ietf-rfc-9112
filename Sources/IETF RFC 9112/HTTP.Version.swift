public import IETF_RFC_9110

extension IETF.RFC.`9112` {
    @frozen public enum Version {}
}

extension IETF.RFC.`9112`.Version {
    public static var value: IETF.RFC.`9110`.Version {
        IETF.RFC.`9110`.Version(major: .one, minor: .one)
    }
}
