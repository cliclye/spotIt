import Foundation

/// One Euro filter for low-latency smoothing of orientation signals.
final class OneEuroFilter {
    private let minCutoff: Double
    private let beta: Double
    private let dCutoff: Double

    private var xPrev: Double?
    private var dxPrev: Double = 0
    private var tPrev: Double?

    init(minCutoff: Double = 1.0, beta: Double = 0.007, dCutoff: Double = 1.0) {
        self.minCutoff = minCutoff
        self.beta = beta
        self.dCutoff = dCutoff
    }

    func filter(_ value: Double, timestamp: Double) -> Double {
        guard let tPrev, let xPrev else {
            self.tPrev = timestamp
            self.xPrev = value
            return value
        }

        let dt = max(timestamp - tPrev, 1.0 / 120.0)
        let dx = (value - xPrev) / dt
        let edx = lowPass(dx, previous: dxPrev, cutoff: dCutoff, dt: dt)
        let cutoff = minCutoff + beta * abs(edx)
        let result = lowPass(value, previous: xPrev, cutoff: cutoff, dt: dt)

        self.xPrev = result
        self.dxPrev = edx
        self.tPrev = timestamp
        return result
    }

    func reset() {
        xPrev = nil
        dxPrev = 0
        tPrev = nil
    }

    private func lowPass(_ value: Double, previous: Double, cutoff: Double, dt: Double) -> Double {
        let tau = 1.0 / (2.0 * .pi * cutoff)
        let alpha = 1.0 / (1.0 + tau / dt)
        return alpha * value + (1.0 - alpha) * previous
    }
}

final class OrientationFilter {
    private let pitchFilter = OneEuroFilter(minCutoff: 0.7, beta: 0.04)
    private let rollFilter = OneEuroFilter(minCutoff: 0.7, beta: 0.04)
    private let yawFilter = OneEuroFilter(minCutoff: 0.6, beta: 0.05)
    private let headingFilter = OneEuroFilter(minCutoff: 0.6, beta: 0.05)
    private let lookBearingFilter = OneEuroFilter(minCutoff: 0.55, beta: 0.06)
    private let lookElevationFilter = OneEuroFilter(minCutoff: 1.4, beta: 0.12)

    func filter(
        pitch: Double,
        roll: Double,
        yaw: Double,
        heading: Double,
        lookBearing: Double,
        lookElevation: Double,
        timestamp: Date
    ) -> (pitch: Double, roll: Double, yaw: Double, heading: Double, lookBearing: Double, lookElevation: Double) {
        let t = timestamp.timeIntervalSince1970
        return (
            pitch: pitchFilter.filter(pitch, timestamp: t),
            roll: rollFilter.filter(roll, timestamp: t),
            yaw: yawFilter.filter(yaw, timestamp: t),
            heading: headingFilter.filter(heading, timestamp: t),
            lookBearing: lookBearingFilter.filter(lookBearing, timestamp: t),
            lookElevation: lookElevationFilter.filter(lookElevation, timestamp: t)
        )
    }

    func reset() {
        pitchFilter.reset()
        rollFilter.reset()
        yawFilter.reset()
        headingFilter.reset()
        lookBearingFilter.reset()
        lookElevationFilter.reset()
    }
}
