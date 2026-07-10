import Combine
import CoreMotion
import Foundation
import simd

@MainActor
final class MotionService: ObservableObject {
    @Published private(set) var pitchDegrees: Double = 0
    @Published private(set) var rollDegrees: Double = 0
    @Published private(set) var yawDegrees: Double = 0
    @Published private(set) var gravity = GravityVector.skyFacingPortrait
    @Published private(set) var lookBearingDegrees: Double = 0
    @Published private(set) var lookElevationDegrees: Double = 0
    @Published private(set) var cameraFrame: CameraFrame = .skyFacingPortrait
    @Published private(set) var attitude: DeviceAttitude = DeviceAttitude.fromCameraFrame(.skyFacingPortrait)
    @Published private(set) var isRunning = false
    @Published private(set) var motionError: String?

    private let motionManager = CMMotionManager()
    private let orientationFilter = OrientationFilter()
    private var headingProvider: () -> Double = { 0 }

    func setHeadingProvider(_ provider: @escaping () -> Double) {
        headingProvider = provider
    }

    func start() {
        guard motionManager.isDeviceMotionAvailable else {
            motionError = "Device motion unavailable"
            return
        }

        motionManager.deviceMotionUpdateInterval = 1.0 / AppConfiguration.geometryUpdateHz
        motionManager.startDeviceMotionUpdates(using: .xTrueNorthZVertical, to: .main) { [weak self] motion, error in
            guard let self, let motion else {
                if let error {
                    Task { @MainActor in self?.motionError = error.localizedDescription }
                }
                return
            }
            Task { @MainActor in
                self.processMotion(motion)
            }
        }
        isRunning = true
        motionError = nil
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
        isRunning = false
    }

    func filteredOrientation(heading: Double, timestamp: Date) -> (
        pitch: Double, roll: Double, yaw: Double, heading: Double,
        lookBearing: Double, lookElevation: Double
    ) {
        orientationFilter.filter(
            pitch: pitchDegrees,
            roll: rollDegrees,
            yaw: yawDegrees,
            heading: heading,
            lookBearing: lookBearingDegrees,
            lookElevation: lookElevationDegrees,
            timestamp: timestamp
        )
    }

    private func processMotion(_ motion: CMDeviceMotion) {
        let attitude = motion.attitude
        let euler = AngleMath.quaternionToEulerYawPitchRoll((
            x: attitude.quaternion.x,
            y: attitude.quaternion.y,
            z: attitude.quaternion.z,
            w: attitude.quaternion.w
        ))
        pitchDegrees = euler.pitch
        rollDegrees = euler.roll
        yawDegrees = euler.yaw

        cameraFrame = CameraFrame.from(rotationMatrix: attitude.rotationMatrix)
        self.attitude = DeviceAttitude(attitude.quaternion, rotationMatrix: attitude.rotationMatrix)
        lookBearingDegrees = CameraAttitude.bearingDegrees(from: cameraFrame.forward)
        lookElevationDegrees = CameraAttitude.elevationDegrees(from: cameraFrame.forward)

        gravity = GravityVector(
            x: motion.gravity.x,
            y: motion.gravity.y,
            z: motion.gravity.z
        )
    }
}
