#if Coder
    extension Llhttp {
        static let differences: [Reason: [String]] = [
            .endOfHead: [
                "request/connection.md:412",
                "request/connection.md:462",
                "request/connection.md:512",
                "request/content-length.md:78",
                "request/content-length.md:103",
                "request/invalid.md:493",
                "request/invalid.md:512",
                "response/connection.md:167",
                "response/connection.md:194",
                "response/connection.md:257",
                "response/invalid.md:215",
            ],
            .skippedBody: [
                "request/content-length.md:447"
            ],
            .bareLineFeed: [
                "request/invalid.md:116",
                "request/invalid.md:257",
                "request/invalid.md:458",
                "response/invalid.md:290",
                "response/invalid.md:330",
                "response/sample.md:333",
            ],
            .anyMethod: [
                "request/invalid.md:69",
                "request/invalid.md:359",
            ],
            .controlInValue: [
                "request/lenient-header-value-relaxed.md:97",
                "request/lenient-headers.md:85",
            ],
            .connectContent: [
                "request/method.md:99"
            ],
            .otherProtocol: [
                "request/method.md:375",
                "request/method.md:405",
                "request/method.md:433",
                "response/sample.md:43",
                "response/sample.md:63",
            ],
            .otherVersion: [
                "request/sample.md:317",
                "response/sample.md:648",
            ],
            .prefaceOfHTTP2: [
                "request/method.md:461"
            ],
            .emptyLineBeforeStatus: [
                "response/connection.md:522",
                "response/connection.md:616",
                "response/pipelining.md:7",
                "response/sample.md:698",
            ],
            .chunkExtension: [
                "request/transfer-encoding.md:384",
                "request/transfer-encoding.md:480",
                "response/transfer-encoding.md:310",
                "response/transfer-encoding.md:407",
            ],
            .fragment: [
                "request/transfer-encoding.md:838",
                "request/transfer-encoding.md:880",
                "request/uri.md:168",
                "url.md:5",
                "url.md:19",
                "url.md:129",
                "url.md:140",
                "url.md:155",
                "url.md:169",
            ],
            .characterOfTarget: [
                "request/uri.md:7",
                "request/uri.md:105",
            ],
            .zoneIdentifier: [
                "url.md:219",
                "url.md:231",
            ],
        ]

        static let lenient: [String] = [
            "request/connection.md:113",
            "request/connection.md:562",
            "request/connection.md:649",
            "request/connection.md:744",
            "request/connection.md:805",
            "request/content-length.md:192",
            "request/content-length.md:232",
            "request/content-length.md:522",
            "request/invalid.md:184",
            "request/invalid.md:571",
            "request/invalid.md:690",
            "request/lenient-header-value-relaxed.md:13",
            "request/lenient-header-value-relaxed.md:41",
            "request/lenient-header-value-relaxed.md:69",
            "request/lenient-header-value-relaxed.md:125",
            "request/lenient-header-value-relaxed.md:160",
            "request/lenient-header-value-relaxed.md:195",
            "request/lenient-headers.md:9",
            "request/lenient-headers.md:37",
            "request/lenient-headers.md:112",
            "request/lenient-version.md:7",
            "request/sample.md:351",
            "request/sample.md:368",
            "request/sample.md:490",
            "request/sample.md:608",
            "request/transfer-encoding.md:592",
            "request/transfer-encoding.md:767",
            "request/transfer-encoding.md:800",
            "request/transfer-encoding.md:1029",
            "request/transfer-encoding.md:1113",
            "request/transfer-encoding.md:1228",
            "request/transfer-encoding.md:1302",
            "response/connection.md:223",
            "response/connection.md:290",
            "response/invalid.md:154",
            "response/invalid.md:307",
            "response/invalid.md:351",
            "response/lenient-version.md:7",
            "response/sample.md:354",
            "response/transfer-encoding.md:451",
        ]
    }
#endif
