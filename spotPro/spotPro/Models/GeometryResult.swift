import Foundation

struct GeometryResult: Equatable, Sendable {
    let aircraft: Aircraft
    let distanceMeters: Double
    let bearingDegrees: Double
    let relativeBearingDegrees: Double
    let elevationAngleDegrees: Double
    let relativePitchDegrees: Double
    /// Strict camera FOV — used for vision verification.
    let passesFOV: Bool
    /// Airborne and within the camera ADS-B radius.
    let passesInRange: Bool
    /// In range, in front of the camera, and projectable onto the overlay.
    let passesDisplay: Bool
}
