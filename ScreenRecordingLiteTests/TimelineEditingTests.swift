import Testing
import AVFoundation
@testable import ScreenRecordingLite

@MainActor
struct TimelineEditingTests {
    private func makeProject() -> Project {
        let project = Project()
        project.duration = CMTime(seconds: 10, preferredTimescale: 600)
        project.segments = [
            Segment(startTime: 0, endTime: 10, speed: 1.0, isEnabled: true)
        ]
        return project
    }

    @Test func movingSplitPointPreservesMinimumNeighborDurations() {
        let project = makeProject()
        project.addSplit(at: 5)

        project.moveSplitPoint(at: 0, to: 7.25)

        #expect(project.splitPoints == [7.25])
        #expect(project.segments.count == 2)
        #expect(project.segments[0].endTime == 7.25)
        #expect(project.segments[1].startTime == 7.25)
    }

    @Test func movingSplitPointClampsAtVideoBounds() {
        let project = makeProject()
        project.addSplit(at: 5)

        project.moveSplitPoint(at: 0, to: 0)

        #expect(project.splitPoints == [0.05])
        #expect(project.segments[0].duration >= 0.05)
        #expect(project.segments[1].duration >= 0.05)
    }
}
