import CoreGraphics
import CoreVideo

enum AircraftFamily: String, Sendable {
    case unknown
    case narrowBody
    case wideBody
    case regional
}

struct AircraftFamilyClassifier {
    /// Placeholder classifier — returns .unknown until a Core ML model is bundled.
    func classify(region: CGRect, in pixelBuffer: CVPixelBuffer) async -> AircraftFamily {
        .unknown
    }

    func typeMatchScore(visionFamily: AircraftFamily, adsbType: String?) -> Double {
        guard visionFamily != .unknown, let adsbType else { return 0.5 }
        let type = adsbType.uppercased()
        switch visionFamily {
        case .narrowBody:
            return type.hasPrefix("B73") || type.hasPrefix("A32") ? 1.0 : 0.2
        case .wideBody:
            return type.hasPrefix("B77") || type.hasPrefix("B78") || type.hasPrefix("A35") ? 1.0 : 0.2
        case .regional:
            return type.hasPrefix("E17") || type.hasPrefix("CRJ") ? 1.0 : 0.2
        case .unknown:
            return 0.5
        }
    }
}
