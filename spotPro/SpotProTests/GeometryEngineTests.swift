import CoreLocation
import XCTest
@testable import spotPro

final class GeometryEngineTests: XCTestCase {
    private let engine = GeometryEngine(fovMarginPercent: 0)

    func testHaversineDistanceKnownPair() {
        let sfo = CLLocationCoordinate2D(latitude: 37.6213, longitude: -122.3790)
        let oak = CLLocationCoordinate2D(latitude: 37.7213, longitude: -122.2210)
        let distance = GeoMath.haversineDistanceMeters(from: sfo, to: oak)
        XCTAssertGreaterThan(distance, 15_000)
        XCTAssertLessThan(distance, 25_000)
    }

    func testAircraftInFOVWhenPointingAtIt() {
        let user = UserPose(
            latitude: 37.6213,
            longitude: -122.3790,
            altitudeMeters: 5,
            headingDegrees: 270,
            pitchDegrees: 15,
            rollDegrees: 0,
            yawDegrees: 270,
            gravity: .skyFacingPortrait,
            attitude: DeviceAttitude.fromCameraFrame(.fromLook(bearingDegrees: 270, elevationDegrees: 15)),
            cameraFrame: .fromLook(bearingDegrees: 270, elevationDegrees: 15),
            lookBearingDegrees: 270,
            lookElevationDegrees: 15,
            timestamp: Date()
        )
        let approach = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 270,
            distanceMeters: 8_000
        )
        let aircraft = Aircraft(
            icao24: "test01",
            callsign: "TST001",
            latitude: approach.latitude,
            longitude: approach.longitude,
            barometricAltitudeMeters: 450,
            groundSpeedMetersPerSecond: 65,
            trueTrackDegrees: 90,
            verticalRateMetersPerSecond: -3,
            aircraftType: "B738",
            registration: nil,
            airline: nil,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let result = engine.evaluate(aircraft: aircraft, userPose: user, intrinsics: .defaultWide)
        XCTAssertTrue(result.passesFOV)
        XCTAssertTrue(result.passesInRange)
        XCTAssertTrue(result.passesDisplay)
        XCTAssertLessThan(abs(result.relativeBearingDegrees), 5)
    }

    func testAircraftOutsideFOVWhenBehindUser() {
        let user = UserPose(
            latitude: 37.6213,
            longitude: -122.3790,
            altitudeMeters: 5,
            headingDegrees: 0,
            pitchDegrees: 0,
            rollDegrees: 0,
            yawDegrees: 0,
            gravity: .skyFacingPortrait,
            attitude: DeviceAttitude.fromCameraFrame(.fromLook(bearingDegrees: 0, elevationDegrees: 0)),
            cameraFrame: .fromLook(bearingDegrees: 0, elevationDegrees: 0),
            lookBearingDegrees: 0,
            lookElevationDegrees: 0,
            timestamp: Date()
        )
        let behind = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 180,
            distanceMeters: 5_000
        )
        let aircraft = Aircraft(
            icao24: "test02",
            callsign: nil,
            latitude: behind.latitude,
            longitude: behind.longitude,
            barometricAltitudeMeters: 1000,
            groundSpeedMetersPerSecond: nil,
            trueTrackDegrees: nil,
            verticalRateMetersPerSecond: nil,
            aircraftType: nil,
            registration: nil,
            airline: nil,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let result = engine.evaluate(aircraft: aircraft, userPose: user, intrinsics: .defaultWide)
        XCTAssertFalse(result.passesFOV)
        XCTAssertTrue(result.passesInRange)
        XCTAssertFalse(result.passesDisplay)
    }
}
