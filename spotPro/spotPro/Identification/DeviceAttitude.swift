import CoreMotion
import Foundation
import simd

/// Device orientation relative to true-north ENU (x = north, y = east, z = up).
struct DeviceAttitude: Equatable, Sendable {
    var x: Double
    var y: Double
    var z: Double
    var w: Double
    private var rotationMatrix: RotationMatrix3?

    init(_ quaternion: CMQuaternion, rotationMatrix: CMRotationMatrix) {
        x = quaternion.x
        y = quaternion.y
        z = quaternion.z
        w = quaternion.w
        self.rotationMatrix = RotationMatrix3(rotationMatrix)
    }

    init(x: Double, y: Double, z: Double, w: Double) {
        self.x = x
        self.y = y
        self.z = z
        self.w = w
        rotationMatrix = nil
    }

    private var simdQuaternion: simd_quatd {
        simd_quatd(ix: x, iy: y, iz: z, r: w)
    }

    /// Transform a reference-frame vector into device coordinates.
    func referenceToDevice(_ vector: simd_double3) -> simd_double3 {
        if let rotationMatrix {
            return rotationMatrix.referenceToDevice(vector)
        }
        return simdQuaternion.act(vector)
    }

    /// Rear-camera look axis in reference ENU.
    var lookVector: simd_double3 {
        simd_normalize(simdQuaternion.inverse.act(simd_double3(0, 0, -1)))
    }

    static func fromCameraFrame(_ frame: CameraFrame) -> DeviceAttitude {
        let deviceZ = -simd_normalize(frame.forward)
        let basis = simd_double3x3(
            simd_normalize(frame.right),
            simd_normalize(frame.up),
            simd_normalize(deviceZ)
        )
        let rotation = simd_transpose(basis)
        let q = simd_quaternion(rotation)
        return DeviceAttitude(x: q.vector.x, y: q.vector.y, z: q.vector.z, w: q.real)
    }

    static let identity = DeviceAttitude(x: 0, y: 0, z: 0, w: 1)
}
