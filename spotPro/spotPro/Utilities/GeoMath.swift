import CoreLocation
import Foundation
import simd

enum GeoMath {
    private static let earthRadiusMeters = 6_371_000.0
    private static let wgs84SemiMajorAxis = 6_378_137.0
    private static let wgs84Flattening = 1.0 / 298.257223563
    private static var wgs84ESquared: Double {
        2 * wgs84Flattening - wgs84Flattening * wgs84Flattening
    }

    static func haversineDistanceMeters(
        from: CLLocationCoordinate2D,
        to: CLLocationCoordinate2D
    ) -> Double {
        let lat1 = AngleMath.degreesToRadians(from.latitude)
        let lat2 = AngleMath.degreesToRadians(to.latitude)
        let deltaLat = AngleMath.degreesToRadians(to.latitude - from.latitude)
        let deltaLon = AngleMath.degreesToRadians(to.longitude - from.longitude)

        let a = sin(deltaLat / 2) * sin(deltaLat / 2)
            + cos(lat1) * cos(lat2) * sin(deltaLon / 2) * sin(deltaLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return earthRadiusMeters * c
    }

    static func initialBearingDegrees(
        from: CLLocationCoordinate2D,
        to: CLLocationCoordinate2D
    ) -> Double {
        let lat1 = AngleMath.degreesToRadians(from.latitude)
        let lat2 = AngleMath.degreesToRadians(to.latitude)
        let deltaLon = AngleMath.degreesToRadians(to.longitude - from.longitude)

        let y = sin(deltaLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(deltaLon)
        let bearing = atan2(y, x)
        return AngleMath.normalize360(AngleMath.radiansToDegrees(bearing))
    }

    static func destinationCoordinate(
        from: CLLocationCoordinate2D,
        bearingDegrees: Double,
        distanceMeters: Double
    ) -> CLLocationCoordinate2D {
        let angularDistance = distanceMeters / earthRadiusMeters
        let bearing = AngleMath.degreesToRadians(bearingDegrees)
        let lat1 = AngleMath.degreesToRadians(from.latitude)
        let lon1 = AngleMath.degreesToRadians(from.longitude)

        let lat2 = asin(
            sin(lat1) * cos(angularDistance)
                + cos(lat1) * sin(angularDistance) * cos(bearing)
        )
        let lon2 = lon1 + atan2(
            sin(bearing) * sin(angularDistance) * cos(lat1),
            cos(angularDistance) - sin(lat1) * sin(lat2)
        )

        return CLLocationCoordinate2D(
            latitude: AngleMath.radiansToDegrees(lat2),
            longitude: AngleMath.radiansToDegrees(lon2)
        )
    }

    /// WGS84 geodetic position → Earth-centered Earth-fixed coordinates (meters).
    static func geodeticToECEF(
        latitude: Double,
        longitude: Double,
        altitudeMeters: Double
    ) -> simd_double3 {
        let lat = AngleMath.degreesToRadians(latitude)
        let lon = AngleMath.degreesToRadians(longitude)
        let sinLat = sin(lat)
        let cosLat = cos(lat)
        let sinLon = sin(lon)
        let cosLon = cos(lon)
        let primeVertical = wgs84SemiMajorAxis / sqrt(1 - wgs84ESquared * sinLat * sinLat)
        let x = (primeVertical + altitudeMeters) * cosLat * cosLon
        let y = (primeVertical + altitudeMeters) * cosLat * sinLon
        let z = (primeVertical * (1 - wgs84ESquared) + altitudeMeters) * sinLat
        return simd_double3(x, y, z)
    }

    /// Rotate an ECEF difference vector into a local ENU frame at the reference geodetic point.
    static func ecefDifferenceToENU(
        vectorECEF: simd_double3,
        referenceLatitude: Double,
        referenceLongitude: Double
    ) -> simd_double3 {
        let lat = AngleMath.degreesToRadians(referenceLatitude)
        let lon = AngleMath.degreesToRadians(referenceLongitude)
        let sinLat = sin(lat)
        let cosLat = cos(lat)
        let sinLon = sin(lon)
        let cosLon = cos(lon)

        let east = -sinLon * vectorECEF.x + cosLon * vectorECEF.y
        let north = -sinLat * cosLon * vectorECEF.x - sinLat * sinLon * vectorECEF.y + cosLat * vectorECEF.z
        let up = cosLat * cosLon * vectorECEF.x + cosLat * sinLon * vectorECEF.y + sinLat * vectorECEF.z
        return simd_double3(north, east, up)
    }

    /// Accurate north/east/up offset between two WGS84 positions, accounting for earth curvature.
    static func geodeticOffsetENU(
        fromLatitude: Double,
        fromLongitude: Double,
        fromAltitudeMeters: Double,
        toLatitude: Double,
        toLongitude: Double,
        toAltitudeMeters: Double
    ) -> simd_double3 {
        let origin = geodeticToECEF(
            latitude: fromLatitude,
            longitude: fromLongitude,
            altitudeMeters: fromAltitudeMeters
        )
        let target = geodeticToECEF(
            latitude: toLatitude,
            longitude: toLongitude,
            altitudeMeters: toAltitudeMeters
        )
        return ecefDifferenceToENU(
            vectorECEF: target - origin,
            referenceLatitude: fromLatitude,
            referenceLongitude: fromLongitude
        )
    }
}
