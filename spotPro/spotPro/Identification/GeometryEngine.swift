import CoreGraphics
import Foundation

struct GeometryEngine {
    let fovMarginPercent: Double

    init(fovMarginPercent: Double = AppConfiguration.fovMarginPercent) {
        self.fovMarginPercent = fovMarginPercent
    }

    func evaluate(
        aircraft: Aircraft,
        userPose: UserPose,
        intrinsics: CameraIntrinsics
    ) -> GeometryResult {
        let distance = CameraDisplayPolicy.distanceMeters(from: userPose, to: aircraft)
        let bearing = GeoMath.initialBearingDegrees(
            from: userPose.coordinate,
            to: aircraft.coordinate
        )
        let elevation = CameraDisplayPolicy.horizonElevationDegrees(user: userPose, aircraft: aircraft)

        let angles = SkyProjection.cameraAngles(user: userPose, aircraft: aircraft)
        let relativeBearing = angles.relativeBearingDegrees
        let relativePitch = angles.relativePitchDegrees

        let hHalf = intrinsics.effectiveHorizontalFOV / 2 * (1 + fovMarginPercent)
        let vHalf = intrinsics.effectiveVerticalFOV / 2 * (1 + fovMarginPercent)
        let passesFOV = angles.depth > 0
            && abs(relativeBearing) <= hHalf
            && abs(relativePitch) <= vHalf

        let passesInRange = CameraDisplayPolicy.isInScanRange(aircraft: aircraft, user: userPose)
            && elevation >= AppConfiguration.minSkyElevationDegrees

        let displayH = intrinsics.effectiveHorizontalFOV / 2 * (1 + AppConfiguration.cameraDisplayFovMarginPercent)
        let displayV = intrinsics.effectiveVerticalFOV / 2 * (1 + AppConfiguration.cameraDisplayFovMarginPercent)
        let passesDisplay = passesInRange
            && angles.depth > 0
            && abs(relativeBearing) <= displayH
            && abs(relativePitch) <= displayV

        return GeometryResult(
            aircraft: aircraft,
            distanceMeters: distance,
            bearingDegrees: bearing,
            relativeBearingDegrees: relativeBearing,
            elevationAngleDegrees: elevation,
            relativePitchDegrees: relativePitch,
            passesFOV: passesFOV,
            passesInRange: passesInRange,
            passesDisplay: passesDisplay
        )
    }

    func evaluateAll(
        aircraft: [Aircraft],
        userPose: UserPose,
        intrinsics: CameraIntrinsics
    ) -> [GeometryResult] {
        aircraft.map { evaluate(aircraft: $0, userPose: userPose, intrinsics: intrinsics) }
    }
}
