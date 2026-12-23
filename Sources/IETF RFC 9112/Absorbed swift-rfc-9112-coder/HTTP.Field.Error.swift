#if Coder
    public import IETF_RFC_9110

    extension IETF.RFC.`9112`.Field {

        @frozen public enum Error: Swift::Error, Equatable {

            case missingColon

            case emptyName

            case whitespaceBeforeColon

            case name(IETF.RFC.`9110`.Field.Name.Error)

            case value(String)

            case obsoleteLineFolding
        }
    }

    extension IETF.RFC.`9112`.Field.Error: Swift.Hashable {}
#endif
