import CoreLocation
import Foundation
import simd

struct GravityVector: Equatable, Sendable {
    var x: Double
    var y: Double
    var z: Double

    /// Phone tilted back, rear camera toward sky (screen toward user).
    static let skyFacingPortrait = GravityVector(x: 0.04, y: -0.28, z: 0.88)
}

struct UserPose: Equatable, Sendable {
    var latitude: Double
    var longitude: Double
    /// Mean sea level altitude from Core Location (meters).
    var altitudeMeters: Double
    /// WGS84 ellipsoid height from Core Location when available (meters).
    var ellipsoidalAltitudeMeters: Double? = nil
    var headingDegrees: Double
    var pitchDegrees: Double
    var rollDegrees: Double
    var yawDegrees: Double
    var gravity: GravityVector
    /// Reference → device orientation from Core Motion.
    var attitude: DeviceAttitude
    /// VR camera orientation in ENU — debug / airport markers.
    var cameraFrame: CameraFrame
    var lookBearingDegrees: Double
    var lookElevationDegrees: Double
    var timestamp: Date

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Eye-level altitude for sky AR — GPS fix plus typical standing observer height.
    var observerAltitudeMeters: Double {
        altitudeMeters + AppConfiguration.observerEyeHeightMeters
    }

    /// Ellipsoid eye-level altitude when GNSS ellipsoid height is available.
    var observerEllipsoidalAltitudeMeters: Double? {
        guard let ellipsoidalAltitudeMeters else { return nil }
        return ellipsoidalAltitudeMeters + AppConfiguration.observerEyeHeightMeters
    }

    static let zero = UserPose(
        latitude: 0,
        longitude: 0,
        altitudeMeters: 0,
        ellipsoidalAltitudeMeters: nil,
        headingDegrees: 0,
        pitchDegrees: 0,
        rollDegrees: 0,
        yawDegrees: 0,
        gravity: .skyFacingPortrait,
        attitude: DeviceAttitude.fromCameraFrame(.skyFacingPortrait),
        cameraFrame: .skyFacingPortrait,
        lookBearingDegrees: 0,
        lookElevationDegrees: 55,
        timestamp: .distantPast
    )

    static func simulatedSFOApproach(panOffsetDegrees: Double = 0) -> UserPose {
        let bearing = AngleMath.normalize360(270 + panOffsetDegrees)
        let elevation = 58.0
        let frame = CameraFrame.fromLook(bearingDegrees: bearing, elevationDegrees: elevation)
        return UserPose(
            latitude: 37.6213,
            longitude: -122.3790,
            altitudeMeters: 5,
            ellipsoidalAltitudeMeters: 5,
            headingDegrees: bearing,
            pitchDegrees: 58,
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
}

enum SimulatedUserPose {
    static func approachScenario(frameIndex: Int) -> UserPose {
        let pan = sin(Double(frameIndex) / 60.0) * 5.0
        return UserPose.simulatedSFOApproach(panOffsetDegrees: pan)
    }
}
