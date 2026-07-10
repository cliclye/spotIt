import CoreGraphics
import Foundation

struct ProjectionEngine {
    func project(
        userPose: UserPose,
        aircraft: Aircraft,
        intrinsics: CameraIntrinsics
    ) -> CGPoint? {
        SkyProjection.project(user: userPose, aircraft: aircraft, intrinsics: intrinsics)
    }

    func project(
        relativeBearingDegrees: Double,
        relativePitchDegrees: Double,
        rollDegrees: Double,
        intrinsics: CameraIntrinsics
    ) -> CGPoint {
        let hHalf = intrinsics.effectiveHorizontalFOV / 2
        let vHalf = intrinsics.effectiveVerticalFOV / 2

        var xNorm = relativeBearingDegrees / hHalf
        var yNorm = -relativePitchDegrees / vHalf

        xNorm = max(-1, min(1, xNorm))
        yNorm = max(-1, min(1, yNorm))

        if abs(rollDegrees) > 0.5 {
            let rollRad = AngleMath.degreesToRadians(-rollDegrees)
            let cosR = cos(rollRad)
            let sinR = sin(rollRad)
            let xr = xNorm * cosR - yNorm * sinR
            let yr = xNorm * sinR + yNorm * cosR
            xNorm = xr
            yNorm = yr
        }

        let width = intrinsics.resolution.width
        let height = intrinsics.resolution.height
        let screenX = (xNorm + 1) / 2 * width
        let screenY = (yNorm + 1) / 2 * height
        return CGPoint(x: screenX, y: screenY)
    }

    func clampToViewport(_ point: CGPoint, intrinsics: CameraIntrinsics, padding: CGFloat = 10) -> CGPoint {
        let width = intrinsics.resolution.width
        let height = intrinsics.resolution.height
        return CGPoint(
            x: min(max(point.x, padding), width - padding),
            y: min(max(point.y, padding), height - padding)
        )
    }

    /// Keeps labels from sliding off the left/right edge while allowing vertical off-screen motion.
    func clampHorizontally(_ point: CGPoint, intrinsics: CameraIntrinsics, padding: CGFloat = 10) -> CGPoint {
        let width = intrinsics.resolution.width
        return CGPoint(
            x: min(max(point.x, padding), width - padding),
            y: point.y
        )
    }

    /// Horizon indicator for a ground landmark (airport) when looking at the sky.
    func projectHorizonIndicator(
        relativeBearingDegrees: Double,
        intrinsics: CameraIntrinsics,
        verticalFraction: CGFloat = 0.86
    ) -> CGPoint {
        let hHalf = intrinsics.effectiveHorizontalFOV / 2
        var xNorm = relativeBearingDegrees / hHalf
        xNorm = max(-1, min(1, xNorm))
        let width = intrinsics.resolution.width
        let height = intrinsics.resolution.height
        let screenX = (xNorm + 1) / 2 * width
        let screenY = height * verticalFraction
        return CGPoint(x: screenX, y: screenY)
    }
}
