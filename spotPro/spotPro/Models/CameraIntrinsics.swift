import CoreGraphics
import Foundation
import UIKit

struct CameraIntrinsics: Equatable, Sendable {
    var horizontalFOVDegrees: Double
    var verticalFOVDegrees: Double
    var zoomFactor: Double
    var resolution: CGSize

    static let defaultWide = CameraIntrinsics(
        horizontalFOVDegrees: 52.0,
        verticalFOVDegrees: 68.0,
        zoomFactor: 1.0,
        resolution: CGSize(
            width: UIScreen.main.bounds.width,
            height: UIScreen.main.bounds.height
        )
    )

    var effectiveHorizontalFOV: Double {
        horizontalFOVDegrees / max(zoomFactor, 0.1)
    }

    var effectiveVerticalFOV: Double {
        verticalFOVDegrees / max(zoomFactor, 0.1)
    }
}
