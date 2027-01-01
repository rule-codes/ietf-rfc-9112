#if Coder
    import Byte
    import Foundation

    extension Llhttp {
        enum Difference: CaseIterable {
            case prefaceOfHTTP2
            case otherProtocol
            case otherVersion
            case fragment
            case characterOfTarget
            case zoneIdentifier
            case controlInValue
            case connectContent
            case skippedBody
            case emptyLineBeforeStatus
            case anyMethod
            case bareLineFeed
            case endOfHead
        }
    }

    extension Llhttp.Difference {
        init?(_ item: Llhttp.Case) {
            guard let difference = Self.allCases.first(where: { $0.holds(for: item) }) else { return nil }
            self = difference
        }

        private func holds(for item: Llhttp.Case) -> Bool {
            let isRequest = item.type.hasPrefix("request")
            let isRefused = item.expected.isRefused
            return switch self {
            case .prefaceOfHTTP2:
                isRequest && item.text.hasPrefix("PRI ")

            case .otherProtocol:
                !isRefused && (item.startLine.contains("RTSP/") || item.startLine.contains("ICE/"))

            case .otherVersion:
                !isRefused && item.type != "url" && !item.text.contains("HTTP/1.")

            case .fragment:
                !isRefused && item.startLine.contains("#")

            case .characterOfTarget:
                !isRefused && isRequest && item.startLine.contains { "\"\\|".contains($0) }

            case .zoneIdentifier:
                !isRefused && item.type == "url" && item.startLine.contains("[") && item.startLine.contains("%")

            case .controlInValue:
                isRefused && item.text.contains("\u{0C}")

            case .connectContent:
                isRequest && item.text.hasPrefix("CONNECT ") && item.text.contains("Content-Length:")

            case .skippedBody:
                isRequest && item.skipsBody

            case .emptyLineBeforeStatus:
                !isRefused && !isRequest && item.hasEmptyLineBeforeStatus

            case .anyMethod:
                isRefused && isRequest && item.log.contains { $0.contains(" error code=6 ") || $0.contains("Invalid method for HTTP/") }

            case .bareLineFeed:
                isRefused && item.bytes.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: false).dropLast().contains { $0.last != UInt8(ascii: "\r") }

            case .endOfHead:
                isRefused && item.completed.actual(piece: item.completed.input.count).isRefused
            }
        }
    }

    extension Llhttp.Case {
        fileprivate var bytes: [UInt8] {
            input.map(\.bitPattern)
        }

        fileprivate var text: String {
            String(decoding: bytes, as: UTF8.self)
        }

        fileprivate var startLine: String {
            String(decoding: bytes.prefix { $0 != UInt8(ascii: "\r") && $0 != UInt8(ascii: "\n") }, as: UTF8.self)
        }

        fileprivate var hasEmptyLineBeforeStatus: Bool {
            let pieces = text.components(separatedBy: "\r\nHTTP/")
            return pieces.dropLast().contains { !$0.hasSuffix("\r\n") || $0.hasSuffix("\r\n\r\n") }
        }

        fileprivate var completed: Self {
            Self(id: id, type: type, skipsBody: skipsBody, input: input + [Byte](utf8: "\r\n\r\n"), log: log)
        }
    }
#endif
