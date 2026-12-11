public import IETF_RFC_9110

extension IETF.RFC.`9112`.Message.Body.Length {

    @frozen public enum Context: Equatable, Hashable {

        case request

        case response(status: IETF.RFC.`9110`.Status, to: IETF.RFC.`9110`.Method)
    }
}
