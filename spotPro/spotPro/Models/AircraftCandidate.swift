import CoreGraphics
import Foundation

struct ConfidenceBreakdown: Equatable, Sendable {
    var bearing: Double
    var elevation: Double
    var centerProximity: Double
    var typeAgreement: Double
    var stability: Double

    var total: Double {
        bearing * ConfidenceScorer.Weights.bearing
            + elevation * ConfidenceScorer.Weights.elevation
            + centerProximity * ConfidenceScorer.Weights.center
            + typeAgreement * ConfidenceScorer.Weights.type
            + stability * ConfidenceScorer.Weights.stability
    }
}

struct AircraftCandidate: Identifiable, Equatable, Sendable {
    var id: String { aircraft.icao24 }
    let aircraft: Aircraft
    var relativeBearingDegrees: Double
    var relativePitchDegrees: Double
    var elevationAngleDegrees: Double
    var distanceMeters: Double
    var screenPoint: CGPoint
    var confidence: Double
    var breakdown: ConfidenceBreakdown
}
