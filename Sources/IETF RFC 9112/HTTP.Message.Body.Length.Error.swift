public import IETF_RFC_9110

extension IETF.RFC.`9112`.Message.Body.Length {

    @frozen public enum Error: Swift::Error, Equatable {

        case transferEncodingWithContentLength

        case transferEncodingWithIncompatibleStatus(IETF.RFC.`9110`.Status)

        case chunkedNotFinal

        case chunkedAppliedMultipleTimes

        case transferEncodingWithoutChunked

        case transferEncodingBeforeChunkedVersion
    }
}

extension IETF.RFC.`9112`.Message.Body.Length.Error: Swift.Hashable {}
