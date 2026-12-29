#if Coder
    import Byte
    import Foundation

    enum Llhttp {
        static let repository = "https://github.com/nodejs/llhttp"
        static let commit = "a3fe8677cf6ce7a01df77013df69367ec3f95faa"
        static let licence = "MIT, a copy in Fixtures/llhttp/LICENSE.md"
    }

    extension Llhttp {
        struct Case {
            let id: String
            let type: String
            let skipsBody: Bool
            let input: [Byte]
            let log: [String]

            var isLenient: Bool { type.contains("lenient") }
        }

        static func files() throws -> [String] {
            let requests = try names(in: "request").map { "request/" + $0 }
            let responses = try names(in: "response").map { "response/" + $0 }
            return requests + responses + ["url.md"]
        }

        static func cases() throws -> [Case] {
            try files().flatMap { file in
                try cases(in: file, text: String(contentsOf: folder.appendingPathComponent(file), encoding: .utf8))
            }
        }

        private static var folder: URL {
            URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/llhttp")
        }

        private static func names(in directory: String) throws -> [String] {
            try FileManager.default.contentsOfDirectory(atPath: folder.appendingPathComponent(directory).path)
                .filter { $0.hasSuffix(".md") }
                .sorted()
        }

        private static func cases(in file: String, text: String) -> [Case] {
            var cases: [Case] = []
            var meta = ""
            var fence: (language: String, line: Int)?
            var block: [String] = []
            var input: (text: String, line: Int, isURL: Bool)?
            let lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
            for (index, line) in lines.enumerated() {
                if let open = fence {
                    guard line == "```" else {
                        block.append(line)
                        continue
                    }
                    let content = block.map { $0 + "\n" }.joined()
                    switch open.language {
                    case "http", "url":
                        input = (content, open.line, open.language == "url")

                    case "log":
                        if let given = input {
                            cases.append(
                                Case(
                                    id: "\(file):\(given.line)",
                                    type: given.isURL ? "url" : value(of: "type", in: meta),
                                    skipsBody: meta.contains("\"skipBody\": true"),
                                    input: bytes(of: given.text),
                                    log: log(of: content)
                                )
                            )
                        }
                        input = nil
                        meta = ""

                    default:
                        break
                    }
                    fence = nil
                    block = []
                } else if line.hasPrefix("```") {
                    fence = (String(line.dropFirst(3)), index + 1)
                } else if line.hasPrefix("<!-- meta=") {
                    meta = line
                }
            }
            return cases
        }

        private static func value(of key: String, in meta: String) -> String {
            guard let found = meta.range(of: "\"\(key)\":") else { return "" }
            return String(meta[found.upperBound...].drop { $0 != "\"" }.dropFirst().prefix { $0 != "\"" })
        }

        private static func log(of content: String) -> [String] {
            content.replacingOccurrences(of: "\\t", with: "\t")
                .replacingOccurrences(of: "\\f", with: "\u{0C}")
                .components(separatedBy: "\n")
                .filter { !$0.isEmpty }
        }

        private static func bytes(of content: String) -> [Byte] {
            var text = content
            if text.hasSuffix("\n") { text.removeLast() }
            text = text.replacingOccurrences(of: "\\\n", with: "", options: .literal)
            text = text.replacingOccurrences(of: "\n", with: "\r\n", options: .literal)
            for (escape, character) in [("\\r", "\r"), ("\\n", "\n"), ("\\t", "\t"), ("\\f", "\u{0C}")] {
                text = text.replacingOccurrences(of: escape, with: character, options: .literal)
            }
            let hexadecimal = unescaped([Byte](utf8: text), introducer: "\\x", radix: 16, longest: .max)
            return unescaped(hexadecimal, introducer: "\\", radix: 8, longest: 3)
        }

        private static func unescaped(_ text: [Byte], introducer: String, radix: Int, longest: Int) -> [Byte] {
            let marker = [Byte](utf8: introducer)
            var result: [Byte] = []
            var index = 0
            while index < text.count {
                if text[index...].starts(with: marker) {
                    var digits = ""
                    var end = index + marker.count
                    while end < text.count, digits.utf8.count < longest {
                        let digit = String(decoding: [text[end].bitPattern], as: UTF8.self)
                        guard Int(digit, radix: radix) != nil else { break }
                        digits += digit
                        end += 1
                    }
                    if !digits.isEmpty, let scalar = UInt32(digits, radix: radix).flatMap(Unicode.Scalar.init) {
                        result += [Byte](utf8: String(scalar))
                        index = end
                        continue
                    }
                }
                result.append(text[index])
                index += 1
            }
            return result
        }
    }
#endif
