# ietf-rfc-9112

Use this package when you read or write HTTP/1.1 messages on a byte stream and need RFC 9112 framing: request and status lines, field lines, chunked bodies, body length and connection reuse.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-9112", branch: "main")`
- `.product(name: "IETF RFC 9112", package: "ietf-rfc-9112")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `IETF RFC 9112` (library)

## Traits

- `Coder`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_9112

- `IETF.RFC.9112` (enum)
- `IETF.RFC.9112.Connection` (struct)
- `IETF.RFC.9112.Connection.Client` (struct)
- `IETF.RFC.9112.Connection.Client.Decoder` (struct)
- `IETF.RFC.9112.Connection.Client.Decoder.Error` (enum)
- `IETF.RFC.9112.Connection.Client.Decoder.Event` (enum)
- `IETF.RFC.9112.Connection.Client.Error` (enum)
- `IETF.RFC.9112.Connection.Client.Event` (enum)
- `IETF.RFC.9112.Connection.Client.State` (enum)
- `IETF.RFC.9112.Connection.Coder` (struct)
- `IETF.RFC.9112.Connection.Coder.Failure` (typealias)
- `IETF.RFC.9112.Connection.Coder.Output` (typealias)
- `IETF.RFC.9112.Connection.Error` (enum)
- `IETF.RFC.9112.Connection.Pipeline` (struct)
- `IETF.RFC.9112.Connection.Pipeline.Pending` (struct)
- `IETF.RFC.9112.Connection.Server` (struct)
- `IETF.RFC.9112.Connection.Server.Decoder` (struct)
- `IETF.RFC.9112.Connection.Server.Decoder.Error` (enum)
- `IETF.RFC.9112.Connection.Server.Decoder.Event` (enum)
- `IETF.RFC.9112.Connection.Server.Error` (enum)
- `IETF.RFC.9112.Connection.Server.Event` (enum)
- `IETF.RFC.9112.Connection.Server.State` (enum)
- `IETF.RFC.9112.Connection.State` (struct)
- `IETF.RFC.9112.Field` (enum)
- `IETF.RFC.9112.Field.Coder` (struct)
- `IETF.RFC.9112.Field.Coder.Failure` (typealias)
- `IETF.RFC.9112.Field.Coder.Output` (typealias)
- `IETF.RFC.9112.Field.Error` (enum)
- `IETF.RFC.9112.Field.ObsFold` (enum)
- `IETF.RFC.9112.Field.ObsFold.Policy` (enum)
- `IETF.RFC.9112.Message` (enum)
- `IETF.RFC.9112.Message.Body` (enum)
- `IETF.RFC.9112.Message.Body.Length` (enum)
- `IETF.RFC.9112.Message.Body.Length.Context` (enum)
- `IETF.RFC.9112.Message.Body.Length.Error` (enum)
- `IETF.RFC.9112.Message.Error` (enum)
- `IETF.RFC.9112.Message.Limits` (struct)
- `IETF.RFC.9112.Message.Sink` (enum)
- `IETF.RFC.9112.Message.Sink.Protocol` (protocol)
- `IETF.RFC.9112.Request` (enum)
- `IETF.RFC.9112.Request.Head` (struct)
- `IETF.RFC.9112.Request.Head.Coder` (struct)
- `IETF.RFC.9112.Request.Head.Coder.Failure` (typealias)
- `IETF.RFC.9112.Request.Head.Coder.Output` (typealias)
- `IETF.RFC.9112.Request.Head.Error` (enum)
- `IETF.RFC.9112.Request.Line` (struct)
- `IETF.RFC.9112.Request.Line.Coder` (struct)
- `IETF.RFC.9112.Request.Line.Coder.Failure` (typealias)
- `IETF.RFC.9112.Request.Line.Coder.Output` (typealias)
- `IETF.RFC.9112.Request.Line.Error` (enum)
- `IETF.RFC.9112.Request.Target` (enum)
- `IETF.RFC.9112.Request.Target.Coder` (struct)
- `IETF.RFC.9112.Request.Target.Coder.Output` (typealias)
- `IETF.RFC.9112.Request.Target.Error` (enum)
- `IETF.RFC.9112.Request.Target.Failure` (enum)
- `IETF.RFC.9112.Request.Target.Policy` (enum)
- `IETF.RFC.9112.Response` (enum)
- `IETF.RFC.9112.Response.Head` (struct)
- `IETF.RFC.9112.Response.Head.Coder` (struct)
- `IETF.RFC.9112.Response.Head.Coder.Failure` (typealias)
- `IETF.RFC.9112.Response.Head.Coder.Output` (typealias)
- `IETF.RFC.9112.Response.Head.Error` (enum)
- `IETF.RFC.9112.Response.Line` (struct)
- `IETF.RFC.9112.Response.Line.Coder` (struct)
- `IETF.RFC.9112.Response.Line.Coder.Failure` (typealias)
- `IETF.RFC.9112.Response.Line.Coder.Output` (typealias)
- `IETF.RFC.9112.Response.Line.Error` (enum)
- `IETF.RFC.9112.Transfer` (enum)
- `IETF.RFC.9112.Transfer.Coding` (enum)
- `IETF.RFC.9112.Transfer.Coding.Chunked` (enum)
- `IETF.RFC.9112.Transfer.Coding.Chunked.Coder` (struct)
- `IETF.RFC.9112.Transfer.Coding.Chunked.Coder.Failure` (typealias)
- `IETF.RFC.9112.Transfer.Coding.Chunked.Coder.Output` (typealias)
- `IETF.RFC.9112.Transfer.Coding.Chunked.Error` (enum)
- `IETF.RFC.9112.Transfer.Coding.Chunked.Extension` (struct)
- `IETF.RFC.9112.Transfer.Coding.Chunked.Result` (struct)
- `IETF.RFC.9112.Transfer.Coding.Chunked.Size` (struct)
- `IETF.RFC.9112.Transfer.Encoding` (struct)
- `IETF.RFC.9112.Transfer.Encoding.Coder` (struct)
- `IETF.RFC.9112.Transfer.Encoding.Coder.Failure` (typealias)
- `IETF.RFC.9112.Transfer.Encoding.Coder.Output` (typealias)
- `IETF.RFC.9112.Transfer.Encoding.Error` (enum)
- `IETF.RFC.9112.Version` (enum)
- `IETF.RFC.9112.Version.Coder` (struct)
- `IETF.RFC.9112.Version.Coder.Failure` (typealias)
- `IETF.RFC.9112.Version.Coder.Output` (typealias)
- `IETF.RFC.9112.Version.Error` (enum)
