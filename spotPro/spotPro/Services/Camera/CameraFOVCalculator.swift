import AVFoundation
import CoreGraphics
import CoreMedia
import Foundation

enum CameraFOVCalculator {
    static func intrinsics(for device: AVCaptureDevice, resolution: CGSize) -> CameraIntrinsics {
        let format = device.activeFormat
        let sensorHorizontalFOV = Double(format.videoFieldOfView)
        let zoom = Double(device.videoZoomFactor)

        let dimensions = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
        let sensorWidth = max(Double(dimensions.width), 1)
        let sensorHeight = max(Double(dimensions.height), 1)
        let sensorVerticalFOV = radiansToDegrees(
            2 * atan(tan(degreesToRadians(sensorHorizontalFOV / 2)) * (sensorHeight / sensorWidth))
        )

        // Rear camera sensor is landscape-native. In portrait UI the wide sensor axis maps to
        // screen height and the narrow sensor axis maps to screen width.
        return CameraIntrinsics(
            horizontalFOVDegrees: sensorVerticalFOV,
            verticalFOVDegrees: sensorHorizontalFOV,
            zoomFactor: zoom,
            resolution: resolution
        )
    }

    static func intrinsicsFromSensor(
        sensorWidthMm: Double,
        focalLengthMm: Double,
        resolution: CGSize,
        zoomFactor: Double = 1.0
    ) -> CameraIntrinsics {
        let sensorHorizontalFOV = radiansToDegrees(2 * atan(sensorWidthMm / (2 * focalLengthMm)))
        let sensorVerticalFOV = radiansToDegrees(
            2 * atan(tan(degreesToRadians(sensorHorizontalFOV / 2)) * (3.0 / 4.0))
        )
        return CameraIntrinsics(
            horizontalFOVDegrees: sensorVerticalFOV,
            verticalFOVDegrees: sensorHorizontalFOV,
            zoomFactor: zoomFactor,
            resolution: resolution
        )
    }

    private static func degreesToRadians(_ d: Double) -> Double {
        AngleMath.degreesToRadians(d)
    }

    private static func radiansToDegrees(_ r: Double) -> Double {
        AngleMath.radiansToDegrees(r)
    }
}
