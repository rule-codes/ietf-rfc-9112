#if Coder
    import Cardinal
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Request.Head {

        public init(
            line: IETF.RFC.`9112`.Request.Line,
            framing headers: IETF.RFC.`9110`.Message.Headers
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
                    .request,
                    transferEncoding: transferEncoding,
                    contentLength: contentLength
                )
            } catch {
                throw .length(error)
            }

            self.init(line: line, headers: headers, length: length)
        }

        public init<Content>(_ message: IETF.RFC.`9112`.Message.Request<Content>) throws(Error) {
            try self.init(
                line: IETF.RFC.`9112`.Request.Line(method: message.method, target: message.target, version: message.version),
                framing: message.headers
            )
        }
    }
#endif
