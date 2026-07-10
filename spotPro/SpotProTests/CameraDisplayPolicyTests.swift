import CoreLocation
import XCTest
@testable import spotPro

final class CameraDisplayPolicyTests: XCTestCase {
    private let user = UserPose(
        latitude: 37.6213,
        longitude: -122.3790,
        altitudeMeters: 5,
        headingDegrees: 270,
        pitchDegrees: 40,
        rollDegrees: 0,
        yawDegrees: 270,
        gravity: .skyFacingPortrait,
        attitude: DeviceAttitude.fromCameraFrame(.fromLook(bearingDegrees: 270, elevationDegrees: 40)),
        cameraFrame: .fromLook(bearingDegrees: 270, elevationDegrees: 40),
        lookBearingDegrees: 270,
        lookElevationDegrees: 40,
        timestamp: Date()
    )

    func testWithin100KmPassesScanRange() {
        let destination = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 270,
            distanceMeters: 99_000
        )
        let aircraft = makeAircraft(at: destination, altitudeMeters: 3_000)
        XCTAssertTrue(CameraDisplayPolicy.isInScanRange(aircraft: aircraft, user: user))
    }

    func testBeyond100KmFailsScanRange() {
        let destination = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 270,
            distanceMeters: 101_000
        )
        let aircraft = makeAircraft(at: destination, altitudeMeters: 3_000)
        XCTAssertFalse(CameraDisplayPolicy.isInScanRange(aircraft: aircraft, user: user))
    }

    func testGroundTrafficExcludedFromScanRange() {
        let destination = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 90,
            distanceMeters: 5_000
        )
        var aircraft = makeAircraft(at: destination, altitudeMeters: 0)
        aircraft.isOnGround = true
        XCTAssertFalse(CameraDisplayPolicy.isInScanRange(aircraft: aircraft, user: user))
    }

    func testInRangeAircraftInFrontPassesDisplay() {
        let engine = GeometryEngine(fovMarginPercent: 0)
        let destination = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 270,
            distanceMeters: 20_000
        )
        let alt = user.observerAltitudeMeters + tan(AngleMath.degreesToRadians(15)) * 20_000
        let aircraft = makeAircraft(at: destination, altitudeMeters: alt)

        let result = engine.evaluate(aircraft: aircraft, userPose: user, intrinsics: .defaultWide)
        XCTAssertTrue(result.passesInRange)
        XCTAssertTrue(result.passesDisplay)
    }

    func testInRangeAircraftBehindUserDoesNotDisplay() {
        let engine = GeometryEngine(fovMarginPercent: 0)
        let behind = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 90,
            distanceMeters: 20_000
        )
        let aircraft = makeAircraft(at: behind, altitudeMeters: 3_000)

        let result = engine.evaluate(aircraft: aircraft, userPose: user, intrinsics: .defaultWide)
        XCTAssertTrue(result.passesInRange)
        XCTAssertFalse(result.passesDisplay)
    }

    private func makeAircraft(at coordinate: CLLocationCoordinate2D, altitudeMeters: Double) -> Aircraft {
        Aircraft(
            icao24: "test",
            callsign: "TST",
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            barometricAltitudeMeters: altitudeMeters,
            groundSpeedMetersPerSecond: 80,
            trueTrackDegrees: 90,
            verticalRateMetersPerSecond: 0,
            aircraftType: "B738",
            registration: nil,
            airline: nil,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )
    }
}
