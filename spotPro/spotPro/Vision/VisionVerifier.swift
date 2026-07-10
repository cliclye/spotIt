import CoreVideo
import Foundation

struct VisionVerificationResult: Sendable {
    let icao24: String
    let detectedFamily: AircraftFamily
    let typeMatchScore: Double
    let inferenceMs: Double
}

actor VisionVerifier {
    private let presenceDetector = AircraftPresenceDetector()
    private let classifier = AircraftFamilyClassifier()
    private var lastInferenceTime: Date = .distantPast
    private let minInterval: TimeInterval
    private var lastPitch: Double = 0
    private var lastYaw: Double = 0
    private var lastMotionTime: Date = .distantPast

    init(maxFPS: Double = AppConfiguration.visionMaxFPS) {
        minInterval = 1.0 / maxFPS
    }

    func updateMotion(pitch: Double, yaw: Double, at date: Date = Date()) {
        lastPitch = pitch
        lastYaw = yaw
        lastMotionTime = date
    }

    func verify(
        pixelBuffer: CVPixelBuffer,
        candidates: [AircraftCandidate]
    ) async -> (results: [VisionVerificationResult], status: VisionStatus) {
        let now = Date()
        guard now.timeIntervalSince(lastInferenceTime) >= minInterval else {
            return ([], .skipped(reason: "throttled"))
        }

        if lastMotionTime != .distantPast {
            let dt = now.timeIntervalSince(lastMotionTime)
            if dt > 0 {
                let angularVelocity = abs(lastYaw) / dt
                if angularVelocity > AppConfiguration.visionAngularVelocityThreshold {
                    return ([], .skipped(reason: "fast motion"))
                }
            }
        }

        let start = CFAbsoluteTimeGetCurrent()
        lastInferenceTime = now

        do {
            let points = candidates.map(\.screenPoint)
            let regions = try await presenceDetector.detectRegions(in: pixelBuffer, near: points)

            var results: [VisionVerificationResult] = []
            for (index, candidate) in candidates.enumerated() {
                let region = index < regions.count ? regions[index] : CGRect(x: 0.4, y: 0.4, width: 0.2, height: 0.1)
                let family = await classifier.classify(region: region, in: pixelBuffer)
                let match = classifier.typeMatchScore(visionFamily: family, adsbType: candidate.aircraft.aircraftType)
                results.append(VisionVerificationResult(
                    icao24: candidate.id,
                    detectedFamily: family,
                    typeMatchScore: match,
                    inferenceMs: 0
                ))
            }

            let ms = (CFAbsoluteTimeGetCurrent() - start) * 1000
            return (results, .completed(inferenceMs: ms))
        } catch {
            return ([], .skipped(reason: error.localizedDescription))
        }
    }
}
