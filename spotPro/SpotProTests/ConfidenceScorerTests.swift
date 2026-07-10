import CoreGraphics
import XCTest
@testable import spotPro

final class ConfidenceScorerTests: XCTestCase {
    func testCenterCandidateScoresHigher() {
        var scorer = ConfidenceScorer()
        let intrinsics = CameraIntrinsics(
            horizontalFOVDegrees: 60,
            verticalFOVDegrees: 45,
            zoomFactor: 1,
            resolution: CGSize(width: 1000, height: 1000)
        )
        let aircraft = Aircraft(
            icao24: "abc",
            callsign: nil,
            latitude: 0,
            longitude: 0,
            barometricAltitudeMeters: 1000,
            groundSpeedMetersPerSecond: nil,
            trueTrackDegrees: nil,
            verticalRateMetersPerSecond: nil,
            aircraftType: nil,
            registration: nil,
            airline: nil,
            origin: nil,
            destination: nil,
            lastUpdated: Date()
        )
        let centerGeo = GeometryResult(
            aircraft: aircraft,
            distanceMeters: 5000,
            bearingDegrees: 0,
            relativeBearingDegrees: 0,
            elevationAngleDegrees: 10,
            relativePitchDegrees: 0,
            passesFOV: true,
            passesInRange: true,
            passesDisplay: true
        )
        let edgeGeo = GeometryResult(
            aircraft: aircraft,
            distanceMeters: 5000,
            bearingDegrees: 0,
            relativeBearingDegrees: 20,
            elevationAngleDegrees: 10,
            relativePitchDegrees: 5,
            passesFOV: true,
            passesInRange: true,
            passesDisplay: true
        )

        let centerBreakdown = scorer.score(
            geometry: centerGeo,
            screenPoint: CGPoint(x: 500, y: 500),
            intrinsics: intrinsics,
            visionTypeMatch: nil
        )
        let edgeBreakdown = scorer.score(
            geometry: edgeGeo,
            screenPoint: CGPoint(x: 900, y: 500),
            intrinsics: intrinsics,
            visionTypeMatch: nil
        )

        XCTAssertGreaterThan(centerBreakdown.total, edgeBreakdown.total)
    }

    func testHysteresisRequiresDeltaAndDuration() {
        var hysteresis = LeaderHysteresis(delta: 0.1, duration: 0.5)
        let a = makeCandidate(icao: "aaa", confidence: 0.8)
        let b = makeCandidate(icao: "bbb", confidence: 0.75)

        let first = hysteresis.selectLeader(from: [a, b], at: Date())
        XCTAssertEqual(first?.id, "aaa")

        let bBetter = makeCandidate(icao: "bbb", confidence: 0.92)
        let t0 = Date()
        let second = hysteresis.selectLeader(from: [a, bBetter], at: t0)
        XCTAssertEqual(second?.id, "aaa")

        let third = hysteresis.selectLeader(from: [a, bBetter], at: t0.addingTimeInterval(0.6))
        XCTAssertEqual(third?.id, "bbb")
    }

    func testWeightSum() {
        let sum = ConfidenceScorer.Weights.bearing
            + ConfidenceScorer.Weights.elevation
            + ConfidenceScorer.Weights.center
            + ConfidenceScorer.Weights.type
            + ConfidenceScorer.Weights.stability
        XCTAssertEqual(sum, 1.0, accuracy: 0.001)
    }

    private func makeCandidate(icao: String, confidence: Double) -> AircraftCandidate {
        AircraftCandidate(
            aircraft: Aircraft(
                icao24: icao,
                callsign: nil,
                latitude: 0,
                longitude: 0,
                barometricAltitudeMeters: nil,
                groundSpeedMetersPerSecond: nil,
                trueTrackDegrees: nil,
                verticalRateMetersPerSecond: nil,
                aircraftType: nil,
                registration: nil,
                airline: nil,
                origin: nil,
                destination: nil,
                lastUpdated: Date()
            ),
            relativeBearingDegrees: 0,
            relativePitchDegrees: 0,
            elevationAngleDegrees: 0,
            distanceMeters: 1000,
            screenPoint: .zero,
            confidence: confidence,
            breakdown: ConfidenceBreakdown(
                bearing: confidence,
                elevation: confidence,
                centerProximity: confidence,
                typeAgreement: 0.5,
                stability: confidence
            )
        )
    }
}
