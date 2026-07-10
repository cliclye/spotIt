import CoreLocation
import Foundation

/// Single source of truth for which aircraft appear on the camera scan overlay.
enum CameraDisplayPolicy {
    static var radiusMeters: Double {
        AppConfiguration.cameraAdsbRadiusKm * 1000
    }

    static func distanceMeters(from user: UserPose, to aircraft: Aircraft) -> Double {
        GeoMath.haversineDistanceMeters(from: user.coordinate, to: aircraft.coordinate)
    }

    static func isWithinRadius(aircraft: Aircraft, user: UserPose) -> Bool {
        distanceMeters(from: user, to: aircraft) <= radiusMeters
    }

    /// Airborne traffic inside the camera query bubble.
    static func isInScanRange(aircraft: Aircraft, user: UserPose) -> Bool {
        aircraft.isAirborne && isWithinRadius(aircraft: aircraft, user: user)
    }

    /// Geometric elevation above the local horizon (degrees). Negative = below horizon.
    static func horizonElevationDegrees(user: UserPose, aircraft: Aircraft) -> Double {
        AltitudeProjection.horizonElevationDegrees(user: user, aircraft: aircraft)
    }

    /// Filter cached ADS-B results to the camera scan radius (defense in depth vs API rounding).
    static func filterInScanRange(_ aircraft: [Aircraft], user: UserPose) -> [Aircraft] {
        aircraft.filter { isInScanRange(aircraft: $0, user: user) }
    }
}
