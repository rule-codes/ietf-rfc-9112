import IETF_RFC_9110

@testable import IETF_RFC_9112

typealias HTTP = IETF.RFC.`9112`

var http10: IETF.RFC.`9110`.Version {
    do throws(IETF.RFC.`9110`.Version.Error) {
        return try IETF.RFC.`9110`.Version(major: 1, minor: 0)
    } catch {
        preconditionFailure("HTTP/1.0 is a valid version: \(error)")
    }
}
