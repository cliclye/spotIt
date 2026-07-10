import ActivityKit
import Foundation

/// Shared Live Activity attributes — must match the widget extension definition.
struct FlightActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var callsign: String
        var origin: String
        var destination: String
        var altitudeFeet: Int
        var speedKnots: Int
        var headingDegrees: Int
        var statusMessage: String
        var progress: Double
        var etaMinutes: Int?
    }

    var airlineName: String
    var icao24: String
}

enum FlightActivitySnapshot {
    static func contentState(
        for aircraft: Aircraft,
        statusMessage: String = "Tracking live position"
    ) -> FlightActivityAttributes.ContentState {
        let feet = Int((aircraft.barometricAltitudeMeters ?? 0) * 3.28084)
        let knots = Int((aircraft.groundSpeedMetersPerSecond ?? 0) * 1.94384)
        let heading = Int(AngleMath.normalize360(aircraft.trueTrackDegrees ?? 0))
        return FlightActivityAttributes.ContentState(
            callsign: SpotProFormatters.flightNumber(from: aircraft),
            origin: aircraft.origin?.uppercased() ?? "—",
            destination: aircraft.destination?.uppercased() ?? "—",
            altitudeFeet: feet,
            speedKnots: knots,
            headingDegrees: heading,
            statusMessage: statusMessage,
            progress: routeProgress(for: aircraft),
            etaMinutes: etaMinutes(for: aircraft)
        )
    }

    static func routeProgress(for aircraft: Aircraft) -> Double {
        guard let dest = aircraft.destination,
              let coord = MajorAirportDatabase.airport(forICAO: dest)?.coordinate else {
            return 0.45
        }
        let remaining = GeoMath.haversineDistanceMeters(from: aircraft.coordinate, to: coord)
        let speed = max(aircraft.groundSpeedMetersPerSecond ?? 1, 1)
        let eta = remaining / speed
        return min(max(1 - (eta / (eta + 3600)), 0.08), 0.92)
    }

    static func etaMinutes(for aircraft: Aircraft) -> Int? {
        guard let dest = aircraft.destination,
              let coord = MajorAirportDatabase.airport(forICAO: dest)?.coordinate,
              let speed = aircraft.groundSpeedMetersPerSecond, speed > 1 else { return nil }
        let minutes = Int(GeoMath.haversineDistanceMeters(from: aircraft.coordinate, to: coord) / speed / 60)
        return minutes > 0 ? minutes : nil
    }
}
