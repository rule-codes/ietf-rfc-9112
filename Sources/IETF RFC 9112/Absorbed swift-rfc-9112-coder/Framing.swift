#if Coder
    import Byte
    import Cardinal
    import Cursor
    import IETF_RFC_9110

    enum Framing {}

    extension Framing {

        static func transferEncoding(
            in headers: IETF.RFC.`9110`.Message.Headers
        ) throws(Error) -> IETF.RFC.`9112`.Transfer.Encoding? {
            let values = headers.values(.transferEncoding)
            guard !values.isEmpty else { return nil }

            let combined = values.map({ $0.text }).joined(separator: ", ")
            guard isTokenList(combined) else { throw .transferEncoding(combined) }
            var input = ArraySlice([Byte](utf8: combined))

            do throws(IETF.RFC.`9112`.Transfer.Encoding.Error) {
                return try IETF.RFC.`9112`.Transfer.Encoding.coder.parse(&input)
            } catch {
                throw .transferEncoding(combined)
            }
        }

        private static func isTokenList(_ text: String) -> Bool {
            text.utf8.split(separator: UInt8(ascii: ",")).allSatisfy { element in
                let isBlank: (UInt8) -> Bool = { $0 == 0x20 || $0 == 0x09 }
                return element.drop(while: isBlank).reversed().drop(while: isBlank).allSatisfy(IETF.RFC.`9110`.Token.isTchar)
            }
        }

        static func contentLength(in headers: IETF.RFC.`9110`.Message.Headers) throws(Error) -> Cardinal? {
            do throws(IETF.RFC.`9110`.Content.Length.Error) {
                return try IETF.RFC.`9110`.Content.Length(headers)?.count
            } catch {
                switch error {
                case .invalid(let text), .excessive(let text): throw .contentLength(text)
                case .conflicting(let values): throw .conflictingContentLength(values)
                }
            }
        }

        static func connection(
            in headers: IETF.RFC.`9110`.Message.Headers
        ) -> IETF.RFC.`9112`.Connection? {
            let values = headers.values(.connection)
            guard !values.isEmpty else { return nil }

            var input = ArraySlice([Byte](utf8: values.map({ $0.text }).joined(separator: ", ")))
            do throws(IETF.RFC.`9112`.Connection.Error) {
                return try IETF.RFC.`9112`.Connection.coder.parse(&input)
            } catch {
                return nil
            }
        }
    }
#endif
