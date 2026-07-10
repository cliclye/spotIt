import CoreGraphics
import Foundation
import simd

/// Pairs observer and aircraft altitudes in a consistent vertical datum for AR projection.
enum AltitudeProjection {
    struct Datum: Equatable, Sendable {
        let userAltitudeMeters: Double
        let targetAltitudeMeters: Double
    }

    static func datum(user: UserPose, aircraft: Aircraft) -> Datum {
        if let geometric = aircraft.geometricAltitudeMeters {
            return Datum(
                userAltitudeMeters: user.observerEllipsoidalAltitudeMeters ?? user.observerAltitudeMeters,
                targetAltitudeMeters: geometric
            )
        }
        if let barometric = aircraft.barometricAltitudeMeters {
            return Datum(
                userAltitudeMeters: user.observerAltitudeMeters,
                targetAltitudeMeters: barometric
            )
        }
        return Datum(
            userAltitudeMeters: user.observerAltitudeMeters,
            targetAltitudeMeters: user.observerAltitudeMeters
        )
    }

    /// Geometric elevation above the local horizon (degrees). Negative = below horizon.
    static func horizonElevationDegrees(user: UserPose, aircraft: Aircraft) -> Double {
        let enu = SkyProjection.localOffsetENU(user: user, aircraft: aircraft)
        let horizontal = hypot(enu.x, enu.y)
        guard horizontal > 1 else { return 0 }
        return AngleMath.radiansToDegrees(atan2(enu.z, horizontal))
    }
}

/// Projects aircraft positions into the camera image using reference ENU → device frame.
enum SkyProjection {
    /// Local tangent-plane offset from user to a ground/sky point in meters (north, east, up).
    static func localOffsetENU(
        user: UserPose,
        latitude: Double,
        longitude: Double,
        elevationMeters: Double
    ) -> simd_double3 {
        GeoMath.geodeticOffsetENU(
            fromLatitude: user.latitude,
            fromLongitude: user.longitude,
            fromAltitudeMeters: user.altitudeMeters,
            toLatitude: latitude,
            toLongitude: longitude,
            toAltitudeMeters: elevationMeters
        )
    }

    /// Local tangent-plane offset from user to aircraft in meters (north, east, up).
    static func localOffsetENU(user: UserPose, aircraft: Aircraft) -> simd_double3 {
        let altitudes = AltitudeProjection.datum(user: user, aircraft: aircraft)
        return GeoMath.geodeticOffsetENU(
            fromLatitude: user.latitude,
            fromLongitude: user.longitude,
            fromAltitudeMeters: altitudes.userAltitudeMeters,
            toLatitude: aircraft.latitude,
            toLongitude: aircraft.longitude,
            toAltitudeMeters: altitudes.targetAltitudeMeters
        )
    }

    struct CameraAngles {
        let relativeBearingDegrees: Double
        let relativePitchDegrees: Double
        let depth: Double
    }

    static func cameraAngles(user: UserPose, aircraft: Aircraft) -> CameraAngles {
        let altitudes = AltitudeProjection.datum(user: user, aircraft: aircraft)
        return cameraAngles(
            user: user,
            latitude: aircraft.latitude,
            longitude: aircraft.longitude,
            elevationMeters: altitudes.targetAltitudeMeters,
            observerAltitudeMeters: altitudes.userAltitudeMeters
        )
    }

    static func cameraAngles(
        user: UserPose,
        latitude: Double,
        longitude: Double,
        elevationMeters: Double,
        observerAltitudeMeters: Double? = nil
    ) -> CameraAngles {
        let enu = GeoMath.geodeticOffsetENU(
            fromLatitude: user.latitude,
            fromLongitude: user.longitude,
            fromAltitudeMeters: observerAltitudeMeters ?? user.altitudeMeters,
            toLatitude: latitude,
            toLongitude: longitude,
            toAltitudeMeters: elevationMeters
        )
        guard simd_length(enu) > 1 else {
            return CameraAngles(relativeBearingDegrees: 0, relativePitchDegrees: 0, depth: -1)
        }
        let device = user.attitude.referenceToDevice(enu)
        let depth = -device.z
        let lateral = device.x
        let vertical = device.y

        return CameraAngles(
            relativeBearingDegrees: AngleMath.radiansToDegrees(atan2(lateral, depth)),
            relativePitchDegrees: AngleMath.radiansToDegrees(atan2(vertical, depth)),
            depth: depth
        )
    }

    /// World-locked projection for a ground landmark (airport, etc.).
    static func projectGround(
        user: UserPose,
        latitude: Double,
        longitude: Double,
        elevationMeters: Double,
        intrinsics: CameraIntrinsics
    ) -> CGPoint? {
        let enu = localOffsetENU(
            user: user,
            latitude: latitude,
            longitude: longitude,
            elevationMeters: elevationMeters
        )
        guard simd_length(enu) > 1 else { return nil }
        let device = user.attitude.referenceToDevice(enu)

        let depth = -device.z
        guard depth > 0.5 else { return nil }

        let hHalfRad = AngleMath.degreesToRadians(intrinsics.effectiveHorizontalFOV / 2)
        let vHalfRad = AngleMath.degreesToRadians(intrinsics.effectiveVerticalFOV / 2)

        let xNorm = (device.x / depth) / tan(hHalfRad)
        let yNorm = -(device.y / depth) / tan(vHalfRad)

        let width = intrinsics.resolution.width
        let height = intrinsics.resolution.height
        return CGPoint(
            x: (xNorm + 1) / 2 * width,
            y: (yNorm + 1) / 2 * height
        )
    }

    /// Aircraft vector in device coordinates (rear camera looks along −Z).
    static func deviceVector(user: UserPose, aircraft: Aircraft) -> simd_double3? {
        let enu = localOffsetENU(user: user, aircraft: aircraft)
        guard simd_length(enu) > 1 else { return nil }
        return user.attitude.referenceToDevice(enu)
    }

    static func project(
        user: UserPose,
        aircraft: Aircraft,
        intrinsics: CameraIntrinsics
    ) -> CGPoint? {
        guard let device = deviceVector(user: user, aircraft: aircraft) else { return nil }

        // +Z device points toward the user; camera looks along −Z.
        let depth = -device.z
        guard depth > 0.5 else { return nil }

        // Portrait UI: sensor horizontal FOV spans screen height; sensor vertical spans screen width.
        let hHalfRad = AngleMath.degreesToRadians(intrinsics.effectiveHorizontalFOV / 2)
        let vHalfRad = AngleMath.degreesToRadians(intrinsics.effectiveVerticalFOV / 2)

        let xNorm = (device.x / depth) / tan(hHalfRad)
        let yNorm = -(device.y / depth) / tan(vHalfRad)

        let width = intrinsics.resolution.width
        let height = intrinsics.resolution.height
        return CGPoint(
            x: (xNorm + 1) / 2 * width,
            y: (yNorm + 1) / 2 * height
        )
    }
}
