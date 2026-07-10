import CoreGraphics
import Foundation

final class AircraftTracker {
    private struct MotionState {
        var point: CGPoint
        var velocity: CGPoint
    }

    private var states: [String: MotionState] = [:]
    private let alpha: Double
    private let prediction: Double
    private let flightTimeEstimator = FlightTimeEstimator()

    init(
        smoothingAlpha: Double = AppConfiguration.trackingSmoothingAlpha,
        predictionFactor: Double = AppConfiguration.trackingPredictionFactor
    ) {
        self.alpha = smoothingAlpha
        self.prediction = predictionFactor
    }

    func track(
        candidates: [AircraftCandidate],
        leader: AircraftCandidate?,
        at date: Date = Date()
    ) -> [TrackedAircraft] {
        let activeIDs = Set(candidates.map(\.id))
        states = states.filter { activeIDs.contains($0.key) }

        return candidates.map { candidate in
            let interpolated = candidate.aircraft.interpolated(at: date)
            let smoothed = smoothPoint(candidate.screenPoint, for: candidate.id)
            return TrackedAircraft(
                aircraft: interpolated,
                screenPoint: smoothed,
                confidence: candidate.confidence,
                distanceMeters: candidate.distanceMeters,
                relativeBearingDegrees: candidate.relativeBearingDegrees,
                elevationAngleDegrees: candidate.elevationAngleDegrees,
                remainingFlightTime: flightTimeEstimator.estimateRemainingTime(for: interpolated),
                isLeader: candidate.id == leader?.id
            )
        }
    }

    private func smoothPoint(_ point: CGPoint, for id: String) -> CGPoint {
        let dt: CGFloat = 1.0 / 60.0

        if var state = states[id] {
            let dx = point.x - state.point.x
            let dy = point.y - state.point.y
            state.velocity = CGPoint(
                x: state.velocity.x + alpha * (dx / dt - state.velocity.x),
                y: state.velocity.y + alpha * (dy / dt - state.velocity.y)
            )
            state.point = CGPoint(
                x: state.point.x + alpha * dx,
                y: state.point.y + alpha * dy
            )
            let predicted = CGPoint(
                x: state.point.x + state.velocity.x * dt * prediction,
                y: state.point.y + state.velocity.y * dt * prediction
            )
            states[id] = state
            return predicted
        }

        states[id] = MotionState(point: point, velocity: .zero)
        return point
    }

    func reset() {
        states.removeAll()
    }
}
