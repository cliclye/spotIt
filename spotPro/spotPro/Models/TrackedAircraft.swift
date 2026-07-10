import CoreGraphics
import Foundation

struct TrackedAircraft: Identifiable, Equatable, Sendable {
    var id: String { aircraft.icao24 }
    let aircraft: Aircraft
    var screenPoint: CGPoint
    var confidence: Double
    var distanceMeters: Double
    var relativeBearingDegrees: Double
    var elevationAngleDegrees: Double
    var remainingFlightTime: String
    var isLeader: Bool
}

struct PipelineDebugState: Equatable, Sendable {
    var userPose: UserPose
    var intrinsics: CameraIntrinsics
    var nearbyAircraftCount: Int
    var fovFilteredCount: Int
    var candidates: [AircraftCandidate]
    var pipelineFPS: Double
    var visionStatus: VisionStatus
    var adsbProviderName: String
    var adsbLastPoll: Date?
    var adsbWarning: String?
    var isSkyFacing: Bool

    static let empty = PipelineDebugState(
        userPose: .zero,
        intrinsics: .defaultWide,
        nearbyAircraftCount: 0,
        fovFilteredCount: 0,
        candidates: [],
        pipelineFPS: 0,
        visionStatus: .idle,
        adsbProviderName: "",
        adsbLastPoll: nil,
        adsbWarning: nil,
        isSkyFacing: true
    )
}

enum VisionStatus: Equatable, Sendable {
    case idle
    case running
    case skipped(reason: String)
    case completed(inferenceMs: Double)

    var displayText: String {
        switch self {
        case .idle: return "idle"
        case .running: return "running"
        case .skipped(let reason): return "skipped: \(reason)"
        case .completed(let ms): return String(format: "last: %.0f ms", ms)
        }
    }
}
