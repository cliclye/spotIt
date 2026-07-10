import Foundation

/// Determines whether the device is oriented for sky spotting.
///
/// Allowed poses:
/// - **Upright vertical** — phone standing, rear camera near the horizon.
/// - **Tilted back** — leaned toward the user, camera elevated toward the sky.
///
/// Rejected: tilted **below** vertical (top of phone tipped forward, camera toward ground).
enum SkyOrientationGate {
    private static let groundGravityYThreshold = 0.25
    private static let tableGravityZThreshold = -0.55
    private static let skyGravityZThreshold = 0.12

    static func isSkyFacing(pose: UserPose) -> Bool {
        let g = pose.gravity

        if g.y >= groundGravityYThreshold {
            return false
        }

        if g.z <= tableGravityZThreshold {
            return false
        }

        if CameraAttitude.isTiltedBelowVertical(g) {
            return false
        }

        if g.z >= skyGravityZThreshold {
            return true
        }

        if CameraAttitude.isUprightVertical(g) {
            return true
        }

        return false
    }
}
