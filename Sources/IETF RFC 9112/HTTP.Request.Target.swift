public import IETF_RFC_3986
public import IETF_RFC_9110

extension IETF.RFC.`9112`.Request {
    @frozen public enum Target: Equatable, Hashable {
        case origin(path: IETF.RFC.`3986`.URI.Path, query: IETF.RFC.`3986`.URI.Query?)
        case absolute(IETF.RFC.`3986`.URI)
        case authority(IETF.RFC.`3986`.URI.Authority)
        case asterisk
    }
}

extension IETF.RFC.`9112`.Request.Target {
    public init(_ target: IETF.RFC.`9110`.Target) throws(Error) {
        switch target {
        case .origin(let path, let query):
            self = .origin(path: path, query: query)

        case .resource(let resource):
            if resource.scheme != nil {
                self = .absolute(resource)
            } else if let path = resource.path {
                self = .origin(path: path, query: resource.query)
            } else {
                throw .path
            }

        case .authority(let authority):
            self = .authority(authority)

        case .asterisk:
            self = .asterisk
        }
    }

    public var semantic: IETF.RFC.`9110`.Target {
        switch self {
        case .origin(let path, let query):
            return .origin(path: path, query: query)

        case .absolute(let resource):
            return .resource(resource)

        case .authority(let authority):
            return .authority(authority)

        case .asterisk:
            return .asterisk
        }
    }
}
