#if Coder
    public import Cardinal

    extension IETF.RFC.`9112`.Message {

        @frozen public enum Error: Swift::Error, Equatable {

            case bareCarriageReturn

            case headSectionTooLong(limit: Cardinal)

            case chunkLineTooLong(limit: Cardinal)

            case trailerSectionTooLong(limit: Cardinal)

            case tooManyInformational(limit: Cardinal)

            case fieldNameTooLong(limit: Cardinal)

            case fieldValueTooLong(limit: Cardinal)

            case tooManyFields(limit: Cardinal)

            case requestTargetTooLong(limit: Cardinal)

            case cut

            case request(IETF.RFC.`9112`.Request.Head.Error)

            case response(IETF.RFC.`9112`.Response.Head.Error)

            case chunked(IETF.RFC.`9112`.Transfer.Coding.Chunked.Error)

            case trailer(IETF.RFC.`9112`.Field.Error)
        }
    }

    extension IETF.RFC.`9112`.Message.Error: Swift.Hashable {}
#endif
