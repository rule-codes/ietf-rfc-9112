#if Coder
    import Byte

    extension Llhttp {
        struct Message: Equatable {
            var method: String?
            var target: String?
            var version = ""
            var status: Int?
            var reason: String?
            var fields: [String] = []
            var body: [Byte] = []
            var trailers: [String] = []
            var isComplete = false
        }

        struct Outcome: Equatable {
            var messages: [Message] = []
            var isRefused = false
            var isUpgrade = false
            var finish: Int?
        }

        static func field(_ name: String, _ value: String) -> String {
            var value = Substring(value)
            while value.utf8.last == 0x20 || value.utf8.last == 0x09 { value.removeLast() }
            return name.lowercased() + ": " + value
        }
    }

    extension Llhttp.Case {
        private static let pauses: Set<String> = ["21", "22", "23"]

        var expected: Llhttp.Outcome {
            var outcome = Llhttp.Outcome()
            var message = Llhttp.Message()
            var spans: [String: [Byte]] = [:]
            var hasHead = false
            var isOpen = false

            func text(_ span: String) -> String {
                String(decoding: spans[span, default: []], as: UTF8.self)
            }

            for line in log {
                var rest = line.drop { $0 != " " }.dropFirst()
                if rest.hasPrefix("len=") { rest = rest.drop { $0 != " " }.dropFirst() }
                if rest.hasPrefix("span[") {
                    let name = String(rest.dropFirst(5).prefix { $0 != "]" })
                    let value = rest.drop { $0 != "=" }.dropFirst()
                    let bytes: [Byte] =
                        switch value {
                        case "cr": [Byte](utf8: "\r")
                        case "lf": [Byte](utf8: "\n")
                        default: [Byte](utf8: String(value.dropFirst().dropLast()))
                        }
                    if name == "body" {
                        message.body += bytes
                    } else {
                        spans[name, default: []] += bytes
                    }
                } else if rest == "message begin" {
                    message = Llhttp.Message()
                    spans = [:]
                    hasHead = false
                    isOpen = true
                } else if rest == "header_value complete" {
                    let field = Llhttp.field(text("header_field"), text("header_value"))
                    if hasHead { message.trailers.append(field) } else { message.fields.append(field) }
                    spans["header_field"] = nil
                    spans["header_value"] = nil
                } else if rest.hasPrefix("headers complete") {
                    hasHead = true
                    if type.hasPrefix("response") {
                        message.status = Int(rest.drop { $0 != "=" }.dropFirst().prefix { $0 != " " })
                        message.reason = text("status")
                    } else {
                        message.method = text("method")
                        message.target = text("url")
                    }
                    message.version = text("version")
                } else if rest == "message complete" {
                    message.isComplete = true
                    outcome.messages.append(message)
                    isOpen = false
                } else if rest.hasPrefix("error code=") {
                    let code = String(rest.dropFirst(11).prefix { $0 != " " })
                    if Self.pauses.contains(code) { outcome.isUpgrade = true } else { outcome.isRefused = true }
                } else if rest.hasPrefix("finish=") {
                    outcome.finish = Int(rest.dropFirst(7))
                }
            }
            if isOpen, hasHead { outcome.messages.append(message) }
            return outcome
        }
    }
#endif
