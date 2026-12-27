/// An atomic snapshot of compressed video output, before muxing or transport submission.
/// Counters belong to one stream-local generation. Start a new measurement when
/// generation changes; never subtract counters from different generations.
public struct VideoCodecOutputStatistics: Sendable, Equatable {
    /// Identifier of the output lifetime, unique within this stream instance.
    public let generation: Int64
    /// Number of compressed bytes emitted in this generation.
    public internal(set) var totalBytes: Int64
    /// Number of nonempty compressed sample buffers emitted in this generation.
    public internal(set) var totalOutputBuffers: Int64
    /// Width in pixels from the latest compressed format, nil before the first output.
    public internal(set) var width: Int32? = nil
    /// Height in pixels from the latest compressed format, nil before the first output.
    public internal(set) var height: Int32? = nil
}
