public import IETF_RFC_9110

extension IETF.RFC.`9112` {
    @frozen public enum Version {}
}

extension IETF.RFC.`9112`.Version {
    public static var value: IETF.RFC.`9110`.Version {
        do throws(IETF.RFC.`9110`.Version.Error) {
            return try IETF.RFC.`9110`.Version(major: 1, minor: 1)
        } catch {
            preconditionFailure("HTTP/1.1 is a valid version: \(error)")
        }
    }
}
