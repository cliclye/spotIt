import XCTest
@testable import spotPro

final class SkyOrientationGateTests: XCTestCase {
  private func pose(
    pitch: Double = 55,
    roll: Double = 0,
    gravity: GravityVector
  ) -> UserPose {
    UserPose(
      latitude: 0,
      longitude: 0,
      altitudeMeters: 0,
      headingDegrees: 0,
      pitchDegrees: pitch,
      rollDegrees: roll,
      yawDegrees: 0,
      gravity: gravity,
      attitude: DeviceAttitude.fromCameraFrame(.fromLook(bearingDegrees: 0, elevationDegrees: pitch)),
      cameraFrame: .fromLook(bearingDegrees: 0, elevationDegrees: pitch),
      lookBearingDegrees: 0,
      lookElevationDegrees: pitch,
      timestamp: Date()
    )
  }

  func testSkyFacingTiltedTowardSky() {
    let sky = pose(
      pitch: 62,
      gravity: GravityVector(x: 0.04, y: -0.28, z: 0.88)
    )
    XCTAssertTrue(SkyOrientationGate.isSkyFacing(pose: sky))
  }

  func testUpsideDownRejected() {
    let upsideDown = pose(
      pitch: -60,
      gravity: GravityVector(x: 0, y: 0.95, z: 0.1)
    )
    XCTAssertFalse(SkyOrientationGate.isSkyFacing(pose: upsideDown))
  }

  func testFlatOnTableRejected() {
    let flat = pose(
      pitch: 0,
      gravity: GravityVector(x: 0.05, y: 0.05, z: -0.98)
    )
    XCTAssertFalse(SkyOrientationGate.isSkyFacing(pose: flat))
  }

  func testUprightVerticalPasses() {
    let upright = pose(
      pitch: 0,
      gravity: GravityVector(x: 0.02, y: -0.96, z: 0.08)
    )
    XCTAssertTrue(SkyOrientationGate.isSkyFacing(pose: upright))
  }

  func testTiltedBelowVerticalRejected() {
    let forward = pose(
      pitch: -12,
      gravity: GravityVector(x: 0.05, y: -0.42, z: -0.02)
    )
    XCTAssertFalse(SkyOrientationGate.isSkyFacing(pose: forward))
  }

  func testFacingDownRejected() {
    let ground = pose(
      pitch: -40,
      gravity: GravityVector(x: 0.1, y: 0.55, z: 0.45)
    )
    XCTAssertFalse(SkyOrientationGate.isSkyFacing(pose: ground))
  }

  func testSimulatedSFOApproachPoseIsSkyFacing() {
    XCTAssertTrue(SkyOrientationGate.isSkyFacing(pose: UserPose.simulatedSFOApproach()))
  }

  func testHighTiltSkyPosePasses() {
    let steepSky = pose(
      pitch: 78,
      gravity: GravityVector(x: 0.02, y: -0.12, z: 0.94)
    )
    XCTAssertTrue(SkyOrientationGate.isSkyFacing(pose: steepSky))
  }
}
