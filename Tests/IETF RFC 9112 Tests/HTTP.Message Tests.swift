import Byte
import IETF_RFC_3986
import IETF_RFC_9110
import IETF_RFC_9112
import Testing

@Suite
struct `HTTP.Message Tests` {
    @Test
    func `semantic request gains an HTTP 1.1 representation`() throws {
        let semantic = IETF.RFC.`9110`.Message.Request<String>(
            method: .get,
            target: .origin(path: try IETF.RFC.`3986`.URI.Path("/greeting"), query: try IETF.RFC.`3986`.URI.Query("name=Ada")),
            content: "hello"
        )

        let representation = try IETF.RFC.`9112`.Message.Request(semantic)

        #expect(representation.version == IETF.RFC.`9112`.Version.value)
        #expect(representation.target == .origin(path: try IETF.RFC.`3986`.URI.Path("/greeting"), query: try IETF.RFC.`3986`.URI.Query("name=Ada")))
        #expect(representation.semantic == semantic)
    }

    @Test
    func `semantic response gains an HTTP 1.1 representation`() {
        let semantic = IETF.RFC.`9110`.Message.Response<String>(
            status: .ok,
            content: "hello"
        )

        let representation = IETF.RFC.`9112`.Message.Response(semantic)

        #expect(representation.version == IETF.RFC.`9112`.Version.value)
        #expect(representation.semantic == semantic)
    }
}
