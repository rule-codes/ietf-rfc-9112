#if Coder
    import Cardinal
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Response.Head {

        public init(
            line: IETF.RFC.`9112`.Response.Line,
            framing headers: IETF.RFC.`9110`.Message.Headers,
            answering method: IETF.RFC.`9110`.Method
        ) throws(Error) {
            let transferEncoding: IETF.RFC.`9112`.Transfer.Encoding?
            let contentLength: Cardinal?
            do throws(Framing.Error) {
                transferEncoding = try Framing.transferEncoding(in: headers)
                contentLength = try Framing.contentLength(in: headers)
            } catch {
                throw Error(error)
            }

            let length: IETF.RFC.`9112`.Message.Body.Length
            do throws(IETF.RFC.`9112`.Message.Body.Length.Error) {
                length = try IETF.RFC.`9112`.Message.Body.Length(
                    .response(status: line.status, to: method),
                    transferEncoding: transferEncoding,
                    contentLength: contentLength
                )
            } catch {
                throw .length(error)
            }

            self.init(line: line, headers: headers, length: length)
        }

        public init<Content>(
            _ message: IETF.RFC.`9112`.Message.Response<Content>,
            answering method: IETF.RFC.`9110`.Method
        ) throws(Error) {
            try self.init(
                line: IETF.RFC.`9112`.Response.Line(version: message.version, status: message.status, reason: message.reason),
                framing: message.headers,
                answering: method
            )
        }
    }
#endif
