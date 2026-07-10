import CoreLocation
import Foundation

struct FlightTimeEstimator {
    func estimateRemainingTime(for aircraft: Aircraft) -> String {
        guard let speed = aircraft.groundSpeedMetersPerSecond,
              speed > 1,
              let destination = aircraft.destination,
              !destination.isEmpty else {
            return "—"
        }

        guard let destCoord = airportCoordinate(for: destination) else {
            return "—"
        }

        let distance = GeoMath.haversineDistanceMeters(
            from: aircraft.coordinate,
            to: destCoord
        )
        let seconds = distance / speed
        guard seconds.isFinite, seconds > 0 else { return "—" }

        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    private func airportCoordinate(for code: String) -> CLLocationCoordinate2D? {
        let airports: [String: CLLocationCoordinate2D] = [
            "SFO": CLLocationCoordinate2D(latitude: 37.6213, longitude: -122.3790),
            "LAX": CLLocationCoordinate2D(latitude: 33.9416, longitude: -118.4085),
            "ATL": CLLocationCoordinate2D(latitude: 33.6407, longitude: -84.4277)
        ]
        return airports[code.uppercased()]
    }
}
