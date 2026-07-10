import CoreMotion
import Foundation
import simd

/// Orthonormal camera axes in ENU world space (x = north, y = east, z = up).
struct CameraFrame: Equatable, Sendable {
    var forward: simd_double3
    var right: simd_double3
    var up: simd_double3

    static let skyFacingPortrait = CameraFrame.fromLook(
        bearingDegrees: 270,
        elevationDegrees: 55,
        deviceRightHint: simd_double3(0, 1, 0)
    )

    /// Build from Core Motion rotation matrix (device → reference / ENU).
    static func from(rotationMatrix m: CMRotationMatrix) -> CameraFrame {
        let forward = simd_normalize(simd_double3(-m.m13, -m.m23, -m.m33))
        let deviceRight = simd_normalize(simd_double3(m.m11, m.m21, m.m31))
        return fromLookDirection(forward, deviceRightHint: deviceRight)
    }

    static func fromLook(
        bearingDegrees: Double,
        elevationDegrees: Double,
        deviceRightHint: simd_double3 = simd_double3(0, 1, 0)
    ) -> CameraFrame {
        let forward = forwardVector(bearingDegrees: bearingDegrees, elevationDegrees: elevationDegrees)
        return fromLookDirection(forward, deviceRightHint: deviceRightHint)
    }

    static func fromLookDirection(
        _ forward: simd_double3,
        deviceRightHint: simd_double3
    ) -> CameraFrame {
        let f = simd_normalize(forward)
        let worldUp = simd_double3(0, 0, 1)

        var right = deviceRightHint - f * simd_dot(deviceRightHint, f)
        if simd_length_squared(right) < 1e-8 {
            right = simd_cross(worldUp, f)
            if simd_length_squared(right) < 1e-8 {
                right = simd_double3(0, 1, 0)
            }
        }
        right = simd_normalize(right)

        var up = simd_cross(f, right)
        up = simd_normalize(up)

        return CameraFrame(forward: f, right: right, up: up)
    }

    static func forwardVector(bearingDegrees: Double, elevationDegrees: Double) -> simd_double3 {
        let bearingRad = AngleMath.degreesToRadians(bearingDegrees)
        let elevationRad = AngleMath.degreesToRadians(elevationDegrees)
        let horizontal = cos(elevationRad)
        return simd_normalize(
            simd_double3(
                horizontal * cos(bearingRad),
                horizontal * sin(bearingRad),
                sin(elevationRad)
            )
        )
    }
}

/// Camera look direction derived from device attitude (true-north reference frame).
enum CameraAttitude {
    /// Unit vector of rear-camera view axis in the ENU reference frame (x=north, y=east, z=up).
    static func lookVector(rotationMatrix m: CMRotationMatrix) -> simd_double3 {
        CameraFrame.from(rotationMatrix: m).forward
    }

    static func lookVector(quaternion: CMQuaternion) -> simd_double3 {
        let q = simd_quatd(
            ix: quaternion.x,
            iy: quaternion.y,
            iz: quaternion.z,
            r: quaternion.w
        )
        return simd_normalize(q.inverse.act(simd_double3(0, 0, -1)))
    }

    static func bearingDegrees(from look: simd_double3) -> Double {
        let bearing = atan2(look.y, look.x)
        return AngleMath.normalize360(AngleMath.radiansToDegrees(bearing))
    }

    static func elevationDegrees(from look: simd_double3) -> Double {
        let horizontal = hypot(look.x, look.y)
        return AngleMath.radiansToDegrees(atan2(look.z, horizontal))
    }

    /// 0…1 how much the device is in a sky-spotting pose.
    ///
    /// Allowed: upright vertical through tilted-back toward the sky.
    /// Rejected: tilted forward below vertical (camera dipping toward the ground).
    static func skyScore(gravity: GravityVector, elevation: Double) -> Double {
        if gravity.y >= 0.25 { return 0 }
        if gravity.z <= -0.55 { return 0 }
        if isTiltedBelowVertical(gravity) { return 0 }

        var score = 0.0

        if gravity.z >= 0.5 { score += 0.6 }
        else if gravity.z >= 0.28 { score += 0.45 }
        else if gravity.z >= 0.12 { score += 0.3 }

        if isUprightVertical(gravity) {
            score += 0.55
        }

        if elevation < -10 { score -= 0.2 }

        return max(0, min(1, score))
    }

    /// Phone standing upright (rear camera near the horizon plane).
    static func isUprightVertical(_ gravity: GravityVector) -> Bool {
        gravity.y <= -0.70 && abs(gravity.z) < 0.42
    }

    /// Top of the phone tipped forward past vertical — camera aimed toward the ground.
    static func isTiltedBelowVertical(_ gravity: GravityVector) -> Bool {
        gravity.y > -0.58 && gravity.z < 0.08
    }
}

/// Debounced sky-facing state — avoids harsh on/off when near the threshold.
final class SkyOrientationController {
    private var smoothedScore: Double = 0

    func update(gravity: GravityVector, lookElevationDegrees: Double) -> (isActive: Bool, blend: Double) {
        let target = CameraAttitude.skyScore(gravity: gravity, elevation: lookElevationDegrees)
        smoothedScore += (target - smoothedScore) * 0.22
        let isActive = smoothedScore > 0.25
        return (isActive, smoothedScore)
    }

    func reset() {
        smoothedScore = 0
    }

    /// Simulator / fresh camera session — skip ramp-up when pose is already sky-facing.
    func presetSkyFacing() {
        smoothedScore = 0.85
    }
}
