import CoreLocation
import Foundation

struct AircraftTrailPoint: Identifiable, Equatable, Sendable {
    let id: UUID
    let coordinate: CLLocationCoordinate2D
    let altitudeMeters: Double?
    let timestamp: Date

    init(coordinate: CLLocationCoordinate2D, altitudeMeters: Double?, timestamp: Date) {
        self.id = UUID()
        self.coordinate = coordinate
        self.altitudeMeters = altitudeMeters
        self.timestamp = timestamp
    }

    static func == (lhs: AircraftTrailPoint, rhs: AircraftTrailPoint) -> Bool {
        lhs.id == rhs.id
            && lhs.coordinate.latitude == rhs.coordinate.latitude
            && lhs.coordinate.longitude == rhs.coordinate.longitude
            && lhs.altitudeMeters == rhs.altitudeMeters
            && lhs.timestamp == rhs.timestamp
    }
}

/// Records aircraft positions over time while the map is active.
@MainActor
final class AircraftTrailStore {
    private var trails: [String: [AircraftTrailPoint]] = [:]

    private let maxPointsPerAircraft = 200
    private let maxAge: TimeInterval = 3_600
    private let minMovementMeters: Double = 15
    private let minSecondsBetweenPoints: TimeInterval = 4

    func record(_ aircraft: [Aircraft], at date: Date = Date()) {
        for ac in aircraft {
            append(
                icao24: ac.icao24,
                coordinate: ac.coordinate,
                altitudeMeters: ac.barometricAltitudeMeters,
                at: date
            )
        }
        pruneStale(before: date.addingTimeInterval(-maxAge))
    }

    func trail(for icao24: String) -> [AircraftTrailPoint] {
        trails[icao24.lowercased()] ?? []
    }

    func coordinates(for icao24: String) -> [CLLocationCoordinate2D] {
        trail(for: icao24).map(\.coordinate)
    }

    func reset() {
        trails.removeAll()
    }

    private func append(
        icao24: String,
        coordinate: CLLocationCoordinate2D,
        altitudeMeters: Double?,
        at date: Date
    ) {
        let key = icao24.lowercased()
        var points = trails[key] ?? []

        if let last = points.last {
            let moved = GeoMath.haversineDistanceMeters(from: last.coordinate, to: coordinate) >= minMovementMeters
            let elapsed = date.timeIntervalSince(last.timestamp) >= minSecondsBetweenPoints
            if !moved && !elapsed {
                return
            }
        }

        points.append(AircraftTrailPoint(
            coordinate: coordinate,
            altitudeMeters: altitudeMeters,
            timestamp: date
        ))

        if points.count > maxPointsPerAircraft {
            points.removeFirst(points.count - maxPointsPerAircraft)
        }

        trails[key] = points
    }

    private func pruneStale(before cutoff: Date) {
        for key in trails.keys {
            trails[key] = trails[key]?.filter { $0.timestamp >= cutoff }
            if trails[key]?.isEmpty == true {
                trails.removeValue(forKey: key)
            }
        }
    }
}
