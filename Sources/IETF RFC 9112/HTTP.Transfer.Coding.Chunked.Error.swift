extension IETF.RFC.`9112`.Transfer.Coding.Chunked {

    @frozen public enum Error: Swift::Error, Equatable {

        case invalidFormat

        case invalidChunkSize

        case incompleteChunk

        case missingCRLF

        case invalidExtension

        case invalidTrailer
    }
}
