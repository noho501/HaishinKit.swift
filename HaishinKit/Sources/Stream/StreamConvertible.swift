import AVFAudio
import AVFoundation
import CoreImage
import CoreMedia

/// The interface is the foundation of the RTMPStream and SRTStream.
public protocol StreamConvertible: Actor, MediaMixerOutput {
    /// The current state of the stream.
    var readyState: StreamReadyState { get }
    /// The sound transform value control.
    var soundTransform: SoundTransform? { get async }
    /// The audio compression properties.
    var audioSettings: AudioCodecSettings { get }
    /// The video compression properties.
    var videoSettings: VideoCodecSettings { get }

    /// Compressed output counters for this stream, independent of network throughput.
    /// Nil before an encoding context exists, during decoding, or after stop/reset.
    /// Read on the stream actor; compare only snapshots from the same generation.
    var videoEncodingStatistics: VideoCodecOutputStatistics? { get }

    /// Sets the bitrate strategy object.
    func setBitRateStrategy(_ bitRateStrategy: (some StreamBitRateStrategy)?)

    /// Sets the audio compression properties.
    func setAudioSettings(_ audioSettings: AudioCodecSettings) throws

    /// Sets the video compression properties.
    func setVideoSettings(_ videoSettings: VideoCodecSettings) throws

    /// Releases the video encoder and recreates it with the current settings.
    ///
    /// Call on the stream actor after a video encoder fault. Keeps the publish
    /// connection, audio converter and output sequence alive. Buffered frames may
    /// be dropped. Creation errors are thrown; fresh input can retry creation.
    /// Does not start a stopped stream or change keyframe/quality settings.
    func resetVideoEncoder() throws

    /// Releases audio and video encoders after a media-services reset.
    ///
    /// Call on the stream actor after restoring the application's audio session
    /// and capture resources. Keeps the publish connection and output sequences
    /// alive; converters resume on fresh input with the current settings.
    /// Video creation errors are thrown. Does not restart capture or a stopped stream.
    func resetMediaEncoders() throws

    /// Sets the sound transform value control.
    func setSoundTransform(_ soundTransfrom: SoundTransform) async

    /// Sets the video input buffer counts.
    func setVideoInputBufferCounts(_ videoInputBufferCounts: Int)

    /// Appends a CMSampleBuffer.
    /// - Parameters:
    ///   - sampleBuffer:The sample buffer to append.
    func append(_ sampleBuffer: CMSampleBuffer)

    /// Appends an AVAudioBuffer.
    /// - Parameters:
    ///   - audioBuffer:The audio buffer to append.
    ///   - when: The audio time to append.
    func append(_ audioBuffer: AVAudioBuffer, when: AVAudioTime)

    /// Attaches an audio player instance for playback.
    func attachAudioPlayer(_ audioPlayer: AudioPlayer?) async

    /// Adds an output observer.
    func addOutput(_ obserber: some StreamOutput)

    /// Removes an output observer.
    func removeOutput(_ observer: some StreamOutput)

    /// Dispatch a network monitor event.
    func dispatch(_ event: NetworkMonitorEvent) async
}

package protocol _Stream: StreamConvertible {
    func didReceive(_ buffer: CMSampleBuffer)
    func didReceive(_ buffer: AVAudioBuffer, when: AVAudioTime)
    var incoming: IncomingStream { get }
    var outgoing: OutgoingStream { get }
    var outputs: [any StreamOutput] { get set }
    var bitRateStrategy: (any StreamBitRateStrategy)? { get set }
}

extension _Stream {
    package func didReceive(_ buffer: CMSampleBuffer) {
        append(buffer)
    }

    package func didReceive(_ buffer: AVAudioBuffer, when: AVAudioTime) {
        append(buffer, when: when)
    }

    public var soundTransform: SoundTransform? {
        get async {
            await incoming.soundTransfrom
        }
    }

    public var audioSettings: AudioCodecSettings {
        outgoing.audioSettings
    }

    public var videoSettings: VideoCodecSettings {
        outgoing.videoSettings
    }

    public func setBitRateStrategy(_ bitRateStrategy: (some StreamBitRateStrategy)?) {
        self.bitRateStrategy = bitRateStrategy
    }

    public var videoEncodingStatistics: VideoCodecOutputStatistics? {
        outgoing.videoEncodingStatistics
    }

    public func resetVideoEncoder() throws {
        try outgoing.resetVideoEncoder()
    }

    public func resetMediaEncoders() throws {
        try outgoing.resetMediaEncoders()
    }

    public func setVideoInputBufferCounts(_ videoInputBufferCounts: Int) {
        outgoing.videoInputBufferCounts = videoInputBufferCounts
    }

    public func setSoundTransform(_ soundTransform: SoundTransform) async {
        await incoming.setSoundTransform(soundTransform)
    }

    public func attachAudioPlayer(_ audioPlayer: AudioPlayer?) async {
        await incoming.attachAudioPlayer(audioPlayer)
    }

    public func addOutput(_ observer: some StreamOutput) {
        guard !outputs.contains(where: { $0 === observer }) else {
            return
        }
        outputs.append(observer)
    }

    public func removeOutput(_ observer: some StreamOutput) {
        if let index = outputs.firstIndex(where: { $0 === observer }) {
            outputs.remove(at: index)
        }
    }
}
