#if Coder
    import Cardinal
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Request.Head {

        public init(
            line: IETF.RFC.`9112`.Request.Line,
            framing headers: IETF.RFC.`9110`.Message.Headers
        ) throws(Error) {
            guard line.version.major == IETF.RFC.`9112`.Version.value.major else { throw .version(line.version) }

            let transferEncoding: IETF.RFC.`9112`.Transfer.Encoding?
            let contentLength: Cardinal?
            do throws(Framing.Error) {
                transferEncoding = try Framing.transferEncoding(in: headers)
                contentLength = try Framing.contentLength(in: headers)
            } catch {
                throw Error(error)
            }

            guard transferEncoding == nil || line.version >= IETF.RFC.`9112`.Version.value else {
                throw .length(.transferEncodingBeforeChunkedVersion)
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

        public init<Content>(_ message: IETF.RFC.`9110`.Message.Request<Content>) throws(Error) {
            let target: IETF.RFC.`9112`.Request.Target
            do throws(IETF.RFC.`9112`.Request.Target.Error) {
                target = try IETF.RFC.`9112`.Request.Target(message.target)
            } catch {
                switch error {
                case .path: throw .line(.target(.path))
                }
            }
            try self.init(
                line: IETF.RFC.`9112`.Request.Line(method: message.method, target: target),
                framing: message.headers
            )
        }
    }
#endif
