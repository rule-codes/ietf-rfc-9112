#if Coder
    extension Llhttp {
        enum Reason: String, CaseIterable {
            case endOfHead =
                "The decoder refuses these octets once their line or head is complete, llhttp at the octet itself. The test completes the head and asks for the refusal."
            case skippedBody =
                "llhttp is told to leave out the body of a request. A server cannot: RFC 9112 section 6.3 reads the body by the request's own framing."
            case bareLineFeed =
                "The decoder takes a line feed alone as the end of a start line or field line, as RFC 9112 section 2.2 allows; llhttp refuses it."
            case anyMethod =
                "A method is a token and none is refused by name (RFC 9110 section 9.1); llhttp knows a closed set of methods for each protocol."
            case controlInValue =
                "RFC 9110 section 5.5 lets a recipient keep a control character other than CR, LF and NUL in a field value; llhttp refuses a form feed."
            case connectContent =
                "The decoder reads a request's body by its Content-Length for each method (RFC 9112 section 6.3); llhttp leaves what follows a CONNECT head to the tunnel."
            case otherProtocol =
                "RTSP and ICE are other protocols. The start line of RFC 9112 names HTTP."
            case otherVersion =
                "A request without a version and a response of another major version are not HTTP/1.1 messages (RFC 9112 section 2.3)."
            case prefaceOfHTTP2 =
                "llhttp stops at the preface of HTTP/2. The decoder reads its first lines as a request PRI and refuses what follows."
            case emptyLineBeforeStatus =
                "The client decoder takes no empty line before a status line; RFC 9112 section 2.2 asks that only of a server, before a request line."
            case chunkExtension =
                "The decoder passes a chunk extension over without reading its grammar, so one that RFC 9112 section 7.1.1 does not produce is not refused."
            case fragment =
                "A request target of RFC 9112 section 3.2 has no fragment."
            case characterOfTarget =
                "RFC 3986 allows neither a quotation mark, a backslash nor a vertical bar in a request target."
            case zoneIdentifier =
                "A host of RFC 3986 has no zone identifier."
        }
    }
#endif
