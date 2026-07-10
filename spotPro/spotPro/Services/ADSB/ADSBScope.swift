import Foundation

enum ADSBScope {
    case camera
    case map

    var radiusKm: Double {
        switch self {
        case .camera: return AppConfiguration.cameraAdsbRadiusKm
        case .map: return AppConfiguration.mapMaxQueryRadiusKm
        }
    }

    var isWorldwide: Bool {
        false
    }

    var displayLabel: String {
        switch self {
        case .camera:
            return "\(Int(radiusKm)) km radius"
        case .map:
            return "Map view"
        }
    }
}
