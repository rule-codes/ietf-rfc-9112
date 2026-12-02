public import RFC_5322
public import RFC_9110

extension IETF.RFC.`9112`.Connection.Pipeline {

    public struct Pending: Equatable {

        public let method: IETF.RFC.`9110`.Method

        public let moment: IETF.RFC.`9110`.Date

        public init(method: IETF.RFC.`9110`.Method, moment: IETF.RFC.`9110`.Date) {
            self.method = method
            self.moment = moment
        }
    }
}
