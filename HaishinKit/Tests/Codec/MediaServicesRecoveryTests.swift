import AVFoundation
import Testing
import VideoToolbox
@testable import HaishinKit

@Suite struct MediaServicesRecoveryTests {
    @Test func videoRecoveryPreservesOutputStream() async throws {
        let codec = VideoCodec()
        codec.settings.videoSize = CGSize(width: 320, height: 240)
        let output = codec.outputStream
        codec.startRunning()
        defer { codec.stopRunning() }

        let first = try makeVideo(at: 1)
        codec.append(first)
        let firstSession = try #require(codec.session) as! VTCompressionSession
        #expect(VTCompressionSessionCompleteFrames(firstSession, untilPresentationTimeStamp: .invalid) == noErr)

        codec.resetSession()
        #expect(codec.isRunning)
        #expect(codec.session == nil)
        codec.append(try makeVideo(at: 2))
        let secondSession = try #require(codec.session) as! VTCompressionSession
        #expect(firstSession !== secondSession)
        #expect(VTCompressionSessionCompleteFrames(secondSession, untilPresentationTimeStamp: .invalid) == noErr)
        codec.stopRunning()

        var times: [Double] = []
        for await sample in output {
            times.append(sample.presentationTimeStamp.seconds)
        }
        #expect(times == [1, 2])
    }

    @Test func invalidVideoSessionRecoversWithoutMediaResetNotification() async throws {
        let codec = VideoCodec()
        codec.settings.videoSize = CGSize(width: 320, height: 240)
        let output = codec.outputStream
        codec.startRunning()
        defer { codec.stopRunning() }

        codec.append(try makeVideo(at: 1))
        let firstSession = try #require(codec.session) as! VTCompressionSession
        #expect(VTCompressionSessionCompleteFrames(firstSession, untilPresentationTimeStamp: .invalid) == noErr)

        // Reproduce a synchronous VT invalid-session error without posting a notification.
        VTCompressionSessionInvalidate(firstSession)
        codec.append(try makeVideo(at: 2))
        #expect(codec.session == nil)
        #expect(codec.isRunning)

        codec.append(try makeVideo(at: 3))
        let recoveredSession = try #require(codec.session) as! VTCompressionSession
        #expect(firstSession !== recoveredSession)
        #expect(VTCompressionSessionCompleteFrames(recoveredSession, untilPresentationTimeStamp: .invalid) == noErr)
        codec.stopRunning()

        var times: [Double] = []
        for await sample in output {
            times.append(sample.presentationTimeStamp.seconds)
        }
        #expect(times == [1, 3])
    }

    @Test func audioRecoveryRecreatesConverterForUnchangedFormat() async throws {
        let codec = AudioCodec()
        let output = codec.outputStream
        codec.startRunning()
        defer { codec.stopRunning() }
        let buffer = try #require(AVAudioPCMBufferFactory.makeSinWave(48000, numSamples: 1024))
        for index in 0..<10 {
            codec.append(buffer, when: AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: 1 + Double(index * 1024) / 48000), sampleTime: 48000 + Int64(index * 1024), atRate: 48000))
        }
        #expect(codec.outputFormat?.sampleRate == 48000)
        codec.resetConverter()
        #expect(codec.isRunning)
        #expect(codec.outputFormat == nil)
        for index in 0..<10 {
            codec.append(buffer, when: AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: 2 + Double(index * 1024) / 48000), sampleTime: 96000 + Int64(index * 1024), atRate: 48000))
        }
        #expect(codec.outputFormat?.sampleRate == 48000)
        codec.stopRunning()

        var times: [Double] = []
        for await (_, time) in output {
            times.append(Double(time.sampleTime) / time.sampleRate)
        }
        #expect(times.contains { $0 >= 1 && $0 < 2 })
        #expect(times.contains { $0 >= 2 })
        #expect(zip(times, times.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test func resettingStoppedCodecsDoesNotStartThem() {
        let video = VideoCodec()
        let audio = AudioCodec()
        video.resetSession()
        audio.resetConverter()
        #expect(!video.isRunning)
        #expect(!audio.isRunning)
    }

    private func makeVideo(at seconds: Int64) throws -> CMSampleBuffer {
        let source = try #require(CMVideoSampleBufferFactory.makeSampleBuffer(width: 320, height: 240))
        var timing = CMSampleTimingInfo(
            duration: CMTime(value: 1, timescale: 30),
            presentationTimeStamp: CMTime(value: seconds, timescale: 1),
            decodeTimeStamp: .invalid
        )
        var sample: CMSampleBuffer?
        #expect(CMSampleBufferCreateCopyWithNewTiming(
            allocator: kCFAllocatorDefault, sampleBuffer: source,
            sampleTimingEntryCount: 1, sampleTimingArray: &timing,
            sampleBufferOut: &sample
        ) == noErr)
        return try #require(sample)
    }
}
