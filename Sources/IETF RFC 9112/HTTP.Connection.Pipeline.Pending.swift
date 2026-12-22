public import IETF_RFC_5322
public import IETF_RFC_9110

extension IETF.RFC.`9112`.Connection.Pipeline {

    @frozen public struct Pending: Equatable {

        public let method: IETF.RFC.`9110`.Method

        public let moment: IETF.RFC.`5322`.DateTime

        public init(method: IETF.RFC.`9110`.Method, moment: IETF.RFC.`5322`.DateTime) {
            self.method = method
            self.moment = moment
        }
    }
}

extension IETF.RFC.`9112`.Connection.Pipeline.Pending: Swift.Hashable {}
