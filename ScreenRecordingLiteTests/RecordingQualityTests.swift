import Testing
import AVFoundation
@testable import ScreenRecordingLite

struct RecordingQualityTests {
    @Test func resolutionPresetsScaleDownWithoutUpscaling() {
        let native = CGSize(width: 3840, height: 2160)

        #expect(RecordingResolution.fullHD1080.resolvedSize(for: native) == CGSize(width: 1920, height: 1080))
        #expect(RecordingResolution.uhd4K.resolvedSize(for: native) == native)
        #expect(RecordingResolution.fullHD1080.resolvedSize(for: CGSize(width: 1280, height: 720)) == CGSize(width: 1280, height: 720))
    }

    @Test func recordingBitrateScalesWithPixelsAndFrameRate() {
        let hd30 = ScreenRecorder.recommendedBitrate(width: 1280, height: 720, frameRate: 30)
        let fullHD60 = ScreenRecorder.recommendedBitrate(width: 1920, height: 1080, frameRate: 60)
        let fourK60 = ScreenRecorder.recommendedBitrate(width: 3840, height: 2160, frameRate: 60)

        #expect(hd30 == 25_000_000)
        #expect(fullHD60 > hd30)
        #expect(fourK60 == 120_000_000)
    }

    @Test @MainActor func splitAtPlayheadKeepsCurrentSegmentSelected() {
        let project = Project()
        project.duration = CMTime(seconds: 10, preferredTimescale: 600)
        project.segments = [Segment(startTime: 0, endTime: 10, speed: 1.0, isEnabled: true)]
        project.playheadTime = 4

        project.splitAtPlayhead()

        #expect(project.splitPoints == [4.0])
        #expect(project.selectedSegmentId == project.segments[1].id)
    }
}
