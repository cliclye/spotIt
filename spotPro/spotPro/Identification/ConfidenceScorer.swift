import Foundation

struct ConfidenceScorer {
    struct Weights {
        static let bearing: Double = 0.30
        static let elevation: Double = 0.25
        static let center: Double = 0.15
        static let type: Double = 0.20
        static let stability: Double = 0.10
    }

    private var rankHistory: [String: [Double]] = [:]
    private let historyLength = 10

    mutating func score(
        geometry: GeometryResult,
        screenPoint: CGPoint,
        intrinsics: CameraIntrinsics,
        visionTypeMatch: Double?
    ) -> ConfidenceBreakdown {
        let hHalf = intrinsics.effectiveHorizontalFOV / 2
        let vHalf = intrinsics.effectiveVerticalFOV / 2

        let bearingScore = max(0, 1 - abs(geometry.relativeBearingDegrees) / hHalf)
        let elevationScore = max(0, 1 - abs(geometry.relativePitchDegrees) / vHalf)

        let centerX = intrinsics.resolution.width / 2
        let centerY = intrinsics.resolution.height / 2
        let dx = (screenPoint.x - centerX) / centerX
        let dy = (screenPoint.y - centerY) / centerY
        let distFromCenter = min(1, sqrt(dx * dx + dy * dy))
        let centerScore = 1 - distFromCenter

        let typeScore = visionTypeMatch ?? 0.5

        let icao = geometry.aircraft.icao24
        var history = rankHistory[icao] ?? []
        history.append(bearingScore)
        if history.count > historyLength {
            history.removeFirst(history.count - historyLength)
        }
        rankHistory[icao] = history
        let stabilityScore = history.reduce(0, +) / Double(history.count)

        return ConfidenceBreakdown(
            bearing: bearingScore,
            elevation: elevationScore,
            centerProximity: centerScore,
            typeAgreement: typeScore,
            stability: stabilityScore
        )
    }

    mutating func reset() {
        rankHistory.removeAll()
    }
}

final class LeaderHysteresis {
    private var currentLeader: String?
    private var challenger: String?
    private var challengerSince: Date?

    private let delta: Double
    private let duration: TimeInterval

    init(delta: Double = AppConfiguration.hysteresisDelta, duration: TimeInterval = AppConfiguration.hysteresisDurationSeconds) {
        self.delta = delta
        self.duration = duration
    }

    func selectLeader(from candidates: [AircraftCandidate], at date: Date = Date()) -> AircraftCandidate? {
        guard let best = candidates.max(by: { $0.confidence < $1.confidence }) else {
            currentLeader = nil
            challenger = nil
            return nil
        }

        guard let leaderID = currentLeader,
              let incumbent = candidates.first(where: { $0.id == leaderID }) else {
            currentLeader = best.id
            challenger = nil
            return best
        }

        if best.id == leaderID {
            challenger = nil
            challengerSince = nil
            return incumbent
        }

        if best.confidence >= incumbent.confidence + delta {
            if challenger == best.id {
                if let since = challengerSince, date.timeIntervalSince(since) >= duration {
                    currentLeader = best.id
                    challenger = nil
                    challengerSince = nil
                    return best
                }
            } else {
                challenger = best.id
                challengerSince = date
            }
            return incumbent
        }

        challenger = nil
        challengerSince = nil
        return incumbent
    }

    func reset() {
        currentLeader = nil
        challenger = nil
        challengerSince = nil
    }
}
