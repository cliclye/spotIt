import CoreLocation
import Foundation

struct Aircraft: Identifiable, Equatable, Sendable {
    var id: String { icao24 }
    let icao24: String
    var callsign: String?
    var latitude: Double
    var longitude: Double
    var barometricAltitudeMeters: Double?
    /// GNSS geometric altitude (WGS84 ellipsoid) when reported by ADS-B.
    var geometricAltitudeMeters: Double?
    var groundSpeedMetersPerSecond: Double?
    var trueTrackDegrees: Double?
    var verticalRateMetersPerSecond: Double?
    var aircraftType: String?
    var registration: String?
    var airline: String?
    var origin: String?
    var destination: String?
    var isOnGround: Bool?
    var lastUpdated: Date

    init(
        icao24: String,
        callsign: String?,
        latitude: Double,
        longitude: Double,
        barometricAltitudeMeters: Double?,
        geometricAltitudeMeters: Double? = nil,
        groundSpeedMetersPerSecond: Double?,
        trueTrackDegrees: Double?,
        verticalRateMetersPerSecond: Double?,
        aircraftType: String?,
        registration: String?,
        airline: String?,
        origin: String?,
        destination: String?,
        isOnGround: Bool? = nil,
        lastUpdated: Date
    ) {
        self.icao24 = icao24
        self.callsign = callsign
        self.latitude = latitude
        self.longitude = longitude
        self.barometricAltitudeMeters = barometricAltitudeMeters
        self.geometricAltitudeMeters = geometricAltitudeMeters
        self.groundSpeedMetersPerSecond = groundSpeedMetersPerSecond
        self.trueTrackDegrees = trueTrackDegrees
        self.verticalRateMetersPerSecond = verticalRateMetersPerSecond
        self.aircraftType = aircraftType
        self.registration = registration
        self.airline = airline
        self.origin = origin
        self.destination = destination
        self.isOnGround = isOnGround
        self.lastUpdated = lastUpdated
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// Airborne traffic only — excludes aircraft on the ground or taxiing.
    var isAirborne: Bool {
        if isOnGround == true { return false }
        let alt = barometricAltitudeMeters ?? 0
        let speed = groundSpeedMetersPerSecond ?? 0
        if alt < AppConfiguration.minAirborneAltitudeMeters && speed < AppConfiguration.minAirborneSpeedMetersPerSecond {
            return false
        }
        return true
    }

    func interpolated(at date: Date) -> Aircraft {
        guard let speed = groundSpeedMetersPerSecond,
              let track = trueTrackDegrees,
              speed > 0 else {
            return self
        }
        let dt = date.timeIntervalSince(lastUpdated)
        guard dt > 0, dt < 30 else { return self }

        let distance = speed * dt
        let newCoord = GeoMath.destinationCoordinate(
            from: coordinate,
            bearingDegrees: track,
            distanceMeters: distance
        )
        var copy = self
        copy.latitude = newCoord.latitude
        copy.longitude = newCoord.longitude
        if let alt = barometricAltitudeMeters, let vr = verticalRateMetersPerSecond {
            copy.barometricAltitudeMeters = alt + vr * dt
        }
        if let alt = geometricAltitudeMeters, let vr = verticalRateMetersPerSecond {
            copy.geometricAltitudeMeters = alt + vr * dt
        }
        return copy
    }
}
