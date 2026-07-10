import CoreGraphics
import XCTest
@testable import spotPro

final class ProjectionEngineTests: XCTestCase {
    private let engine = ProjectionEngine()

    func testCenterProjection() {
        let intrinsics = CameraIntrinsics(
            horizontalFOVDegrees: 60,
            verticalFOVDegrees: 45,
            zoomFactor: 1,
            resolution: CGSize(width: 1000, height: 1000)
        )
        let point = engine.project(
            relativeBearingDegrees: 0,
            relativePitchDegrees: 0,
            rollDegrees: 0,
            intrinsics: intrinsics
        )
        XCTAssertEqual(point.x, 500, accuracy: 1)
        XCTAssertEqual(point.y, 500, accuracy: 1)
    }

    func testRightEdgeProjection() {
        let intrinsics = CameraIntrinsics(
            horizontalFOVDegrees: 60,
            verticalFOVDegrees: 45,
            zoomFactor: 1,
            resolution: CGSize(width: 1000, height: 1000)
        )
        let point = engine.project(
            relativeBearingDegrees: 30,
            relativePitchDegrees: 0,
            rollDegrees: 0,
            intrinsics: intrinsics
        )
        XCTAssertEqual(point.x, 1000, accuracy: 1)
        XCTAssertEqual(point.y, 500, accuracy: 1)
    }

    func testZoomNarrowsFOV() {
        let base = CameraIntrinsics(
            horizontalFOVDegrees: 60,
            verticalFOVDegrees: 45,
            zoomFactor: 1,
            resolution: CGSize(width: 1000, height: 1000)
        )
        let zoomed = CameraIntrinsics(
            horizontalFOVDegrees: 60,
            verticalFOVDegrees: 45,
            zoomFactor: 2,
            resolution: CGSize(width: 1000, height: 1000)
        )
        let basePoint = engine.project(
            relativeBearingDegrees: 15,
            relativePitchDegrees: 0,
            rollDegrees: 0,
            intrinsics: base
        )
        let zoomedPoint = engine.project(
            relativeBearingDegrees: 15,
            relativePitchDegrees: 0,
            rollDegrees: 0,
            intrinsics: zoomed
        )
        XCTAssertGreaterThan(zoomedPoint.x, basePoint.x)
    }
}
