import Foundation

enum AngleMath {
    static func degreesToRadians(_ degrees: Double) -> Double {
        degrees * .pi / 180.0
    }

    static func radiansToDegrees(_ radians: Double) -> Double {
        radians * 180.0 / .pi
    }

    static func normalize180(_ degrees: Double) -> Double {
        var angle = degrees.truncatingRemainder(dividingBy: 360.0)
        if angle > 180.0 { angle -= 360.0 }
        if angle < -180.0 { angle += 360.0 }
        return angle
    }

    static func normalize360(_ degrees: Double) -> Double {
        var angle = degrees.truncatingRemainder(dividingBy: 360.0)
        if angle < 0 { angle += 360.0 }
        return angle
    }

    /// Signed shortest angle from `from` to `to` in degrees (−180…180).
    static func signedDeltaDegrees(from: Double, to: Double) -> Double {
        normalize180(to - from)
    }

    static func quaternionToEulerYawPitchRoll(_ q: (x: Double, y: Double, z: Double, w: Double)) -> (yaw: Double, pitch: Double, roll: Double) {
        let sinrCosp = 2.0 * (q.w * q.x + q.y * q.z)
        let cosrCosp = 1.0 - 2.0 * (q.x * q.x + q.y * q.y)
        let roll = atan2(sinrCosp, cosrCosp)

        let sinp = 2.0 * (q.w * q.y - q.z * q.x)
        let pitch: Double
        if abs(sinp) >= 1 {
            pitch = copysign(.pi / 2, sinp)
        } else {
            pitch = asin(sinp)
        }

        let sinyCosp = 2.0 * (q.w * q.z + q.x * q.y)
        let cosyCosp = 1.0 - 2.0 * (q.y * q.y + q.z * q.z)
        let yaw = atan2(sinyCosp, cosyCosp)

        return (
            yaw: radiansToDegrees(yaw),
            pitch: radiansToDegrees(pitch),
            roll: radiansToDegrees(roll)
        )
    }
}
