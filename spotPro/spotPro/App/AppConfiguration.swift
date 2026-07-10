import Foundation

enum AppConfiguration {
    /// Camera sky-spotting: only match/project aircraft within this radius.
    static let cameraAdsbRadiusKm: Double = 100
    /// Map: max query radius (adsb.lol caps at 250 nm).
    static let mapMaxQueryRadiusKm: Double = 463
    /// Minimum baro altitude (m) to treat as flying when on_ground is unknown.
    static let minAirborneAltitudeMeters: Double = 150
    /// Minimum ground speed (m/s) to treat as flying when on_ground is unknown.
    static let minAirborneSpeedMetersPerSecond: Double = 12
    /// Minimum geometric elevation above horizon to treat as sky traffic (not ground clutter).
    static let minSkyElevationDegrees: Double = 0
    /// Standing observer eye height above GPS ground/fix (meters) for sky AR projection.
    static let observerEyeHeightMeters: Double = 1.65
    /// Extra FOV margin when running vision on multiple candidates.
    static let cameraDisplayFovMarginPercent: Double = 0.12
    /// Primary feed poll interval (adsb.lol); OpenSky fallback shares this cadence.
    static let adsbPollIntervalSeconds: Double = 8
    /// Shorter interval while the feed is still empty (first-load boost).
    static let adsbFastPollIntervalSeconds: Double = 4
    /// Reuse in-memory cache this long when switching screens (camera ↔ map ↔ home).
    static let adsbCacheReuseMaxAgeSeconds: Double = 90
    /// Cooldown after HTTP 429 before trying again.
    static let adsbRateLimitCooldownSeconds: Double = 45
    static let geometryUpdateHz: Double = 60
    static let fovMarginPercent: Double = 0.05
    static let visionMaxFPS: Double = 4
    static let visionAngularVelocityThreshold: Double = 45
    /// VR overlay: no smoothing — labels must stay world-locked to the sky.
    static let trackingSmoothingAlpha: Double = 1.0
    static let trackingPredictionFactor: Double = 0.0
    static let hysteresisDelta: Double = 0.1
    static let hysteresisDurationSeconds: Double = 0.5
    static let useSimulatorMocks: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }()
}
