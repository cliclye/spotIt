import CoreMotion
import Foundation
import simd

/// 3×3 rotation from reference (ENU) → device coordinates (Core Motion layout).
struct RotationMatrix3: Equatable, Sendable {
    var m11: Double
    var m12: Double
    var m13: Double
    var m21: Double
    var m22: Double
    var m23: Double
    var m31: Double
    var m32: Double
    var m33: Double

    init(_ matrix: CMRotationMatrix) {
        m11 = matrix.m11
        m12 = matrix.m12
        m13 = matrix.m13
        m21 = matrix.m21
        m22 = matrix.m22
        m23 = matrix.m23
        m31 = matrix.m31
        m32 = matrix.m32
        m33 = matrix.m33
    }

    /// Device basis rows expressed in reference ENU (matches `CMRotationMatrix` multiply).
    init(deviceRight: simd_double3, deviceUp: simd_double3, cameraForward: simd_double3) {
        let deviceZ = -simd_normalize(cameraForward)
        let right = simd_normalize(deviceRight)
        let up = simd_normalize(deviceUp)
        m11 = right.x
        m12 = right.y
        m13 = right.z
        m21 = up.x
        m22 = up.y
        m23 = up.z
        m31 = deviceZ.x
        m32 = deviceZ.y
        m33 = deviceZ.z
    }

    /// v_device = R × v_reference (Apple Core Motion convention).
    func referenceToDevice(_ vector: simd_double3) -> simd_double3 {
        simd_double3(
            m11 * vector.x + m12 * vector.y + m13 * vector.z,
            m21 * vector.x + m22 * vector.y + m23 * vector.z,
            m31 * vector.x + m32 * vector.y + m33 * vector.z
        )
    }
}
