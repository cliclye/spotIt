import CoreLocation
import CoreMotion
import XCTest
@testable import spotPro

final class SkyProjectionTests: XCTestCase {
    private let intrinsics = CameraIntrinsics(
        horizontalFOVDegrees: 52,
        verticalFOVDegrees: 68,
        zoomFactor: 1,
        resolution: CGSize(width: 1000, height: 1000)
    )

    private func makePose(bearing: Double, elevation: Double) -> UserPose {
        let frame = CameraFrame.fromLook(bearingDegrees: bearing, elevationDegrees: elevation)
        return UserPose(
            latitude: 37.6213,
            longitude: -122.3790,
            altitudeMeters: 5,
            headingDegrees: bearing,
            pitchDegrees: elevation,
            rollDegrees: 0,
            yawDegrees: bearing,
            gravity: .skyFacingPortrait,
            attitude: DeviceAttitude.fromCameraFrame(frame),
            cameraFrame: frame,
            lookBearingDegrees: bearing,
            lookElevationDegrees: elevation,
            timestamp: Date()
        )
    }

    func testAircraftCenteredWhenLookPointsAtIt() {
        let user = makePose(bearing: 270, elevation: 12)
        let destination = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 270,
            distanceMeters: 8_000
        )
        let alt = user.observerAltitudeMeters + tan(AngleMath.degreesToRadians(12)) * 8_000
        let aircraft = Aircraft(
            icao24: "test01",
            callsign: "TST001",
            latitude: destination.latitude,
            longitude: destination.longitude,
            barometricAltitudeMeters: alt,
            groundSpeedMetersPerSecond: 65,
            trueTrackDegrees: 90,
            verticalRateMetersPerSecond: 0,
            aircraftType: "B738",
            registration: nil,
            airline: nil,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let point = SkyProjection.project(user: user, aircraft: aircraft, intrinsics: intrinsics)
        XCTAssertNotNil(point)
        XCTAssertEqual(point?.x ?? 0, 500, accuracy: 50)
        XCTAssertEqual(point?.y ?? 0, 500, accuracy: 50)
    }

    func testAircraftMovesUpWhenPhoneIsLowered() {
        let user = makePose(bearing: 270, elevation: 40)
        let destination = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 270,
            distanceMeters: 8_000
        )
        let alt = user.observerAltitudeMeters + tan(AngleMath.degreesToRadians(20)) * 8_000
        let aircraft = Aircraft(
            icao24: "test02",
            callsign: "TST002",
            latitude: destination.latitude,
            longitude: destination.longitude,
            barometricAltitudeMeters: alt,
            groundSpeedMetersPerSecond: 65,
            trueTrackDegrees: 90,
            verticalRateMetersPerSecond: 0,
            aircraftType: "B738",
            registration: nil,
            airline: nil,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )

        let highLook = SkyProjection.project(user: user, aircraft: aircraft, intrinsics: intrinsics)
        let lowered = makePose(bearing: 270, elevation: 10)
        let lowLook = SkyProjection.project(user: lowered, aircraft: aircraft, intrinsics: intrinsics)

        XCTAssertNotNil(highLook)
        XCTAssertNotNil(lowLook)
        XCTAssertLessThan(lowLook?.y ?? 0, highLook?.y ?? 0)
    }

    func testAircraftShiftsHorizontallyWhenUserPansAway() {
        let destination = GeoMath.destinationCoordinate(
            from: CLLocationCoordinate2D(latitude: 37.6213, longitude: -122.3790),
            bearingDegrees: 270,
            distanceMeters: 12_000
        )
        let aircraft = Aircraft(
            icao24: "test03",
            callsign: "TST003",
            latitude: destination.latitude,
            longitude: destination.longitude,
            barometricAltitudeMeters: 2_500,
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

        let centered = makePose(bearing: 270, elevation: 25)
        let panned = makePose(bearing: 300, elevation: 25)

        let centerPoint = SkyProjection.project(user: centered, aircraft: aircraft, intrinsics: intrinsics)
        let pannedPoint = SkyProjection.project(user: panned, aircraft: aircraft, intrinsics: intrinsics)

        XCTAssertNotNil(centerPoint)
        XCTAssertNotNil(pannedPoint)
        XCTAssertLessThan(pannedPoint?.x ?? 0, centerPoint?.x ?? 0)
    }

    func testObserverEyeHeightRaisesAircraftOnScreen() {
        let user = makePose(bearing: 270, elevation: 25)
        let destination = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 270,
            distanceMeters: 10_000
        )
        let aircraft = Aircraft(
            icao24: "test05",
            callsign: "TST005",
            latitude: destination.latitude,
            longitude: destination.longitude,
            barometricAltitudeMeters: 2_500,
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

        let projectedY = SkyProjection.project(user: user, aircraft: aircraft, intrinsics: intrinsics)?.y

        var groundUser = user
        groundUser.altitudeMeters -= AppConfiguration.observerEyeHeightMeters
        let groundY = SkyProjection.project(user: groundUser, aircraft: aircraft, intrinsics: intrinsics)?.y

        XCTAssertNotNil(projectedY)
        XCTAssertNotNil(groundY)
        XCTAssertLessThan(projectedY ?? 0, groundY ?? 0, "Eye-level observer should place aircraft higher than ground-level GPS")
    }

    func testHigherAltitudeAppearsHigherOnScreen() {
        let user = makePose(bearing: 270, elevation: 25)
        let destination = GeoMath.destinationCoordinate(
            from: user.coordinate,
            bearingDegrees: 270,
            distanceMeters: 12_000
        )

        func project(at altitudeMeters: Double) -> CGFloat? {
            let aircraft = Aircraft(
                icao24: "test04",
                callsign: "TST004",
                latitude: destination.latitude,
                longitude: destination.longitude,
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
            return SkyProjection.project(user: user, aircraft: aircraft, intrinsics: intrinsics)?.y
        }

        let lowPoint = project(at: 1_500)
        let highPoint = project(at: 9_000)

        XCTAssertNotNil(lowPoint)
        XCTAssertNotNil(highPoint)
        XCTAssertLessThan(highPoint ?? 0, lowPoint ?? 0, "Higher aircraft should appear higher on screen (smaller y)")
    }

    func testDifferentBearingsSpreadHorizontally() {
        let user = makePose(bearing: 270, elevation: 25)
        var xs: [CGFloat] = []

        for bearing in [240.0, 255.0, 285.0, 300.0] {
            let destination = GeoMath.destinationCoordinate(
                from: user.coordinate,
                bearingDegrees: bearing,
                distanceMeters: 10_000
            )
            let aircraft = Aircraft(
                icao24: "test\(Int(bearing))",
                callsign: "TST",
                latitude: destination.latitude,
                longitude: destination.longitude,
                barometricAltitudeMeters: 2_800,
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
            if let point = SkyProjection.project(user: user, aircraft: aircraft, intrinsics: intrinsics) {
                xs.append(point.x)
            }
        }

        XCTAssertEqual(xs.count, 4)
        let spread = (xs.max() ?? 0) - (xs.min() ?? 0)
        XCTAssertGreaterThan(spread, 120)
    }
}
