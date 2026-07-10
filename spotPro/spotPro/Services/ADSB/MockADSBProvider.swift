import CoreLocation
import Foundation

struct MockADSBProvider: ADSBProvider {
    let providerName = "Mock"

    private struct Template {
        let callsign: String
        let airline: String
        let type: String
        let origin: String?
        let destination: String?
        let altitudeMeters: Double
        let speedMS: Double
        let track: Double
        let verticalRate: Double
    }

    private struct Hub {
        let name: String
        let latitude: Double
        let longitude: Double
    }

    private static let hubs: [Hub] = [
        Hub(name: "SFO", latitude: 37.6213, longitude: -122.3790),
        Hub(name: "LAX", latitude: 33.9425, longitude: -118.4081),
        Hub(name: "JFK", latitude: 40.6413, longitude: -73.7781),
        Hub(name: "ORD", latitude: 41.9742, longitude: -87.9073),
        Hub(name: "ATL", latitude: 33.6407, longitude: -84.4277),
        Hub(name: "LHR", latitude: 51.4700, longitude: -0.4543),
        Hub(name: "CDG", latitude: 49.0097, longitude: 2.5479),
        Hub(name: "FRA", latitude: 50.0379, longitude: 8.5622),
        Hub(name: "DXB", latitude: 25.2532, longitude: 55.3657),
        Hub(name: "HND", latitude: 35.5494, longitude: 139.7798),
        Hub(name: "SIN", latitude: 1.3644, longitude: 103.9915),
        Hub(name: "SYD", latitude: -33.9399, longitude: 151.1753)
    ]

    private static let fleet: [Template] = [
        Template(callsign: "UAL123", airline: "United", type: "B738", origin: "LAX", destination: "SFO", altitudeMeters: 450, speedMS: 65, track: 90, verticalRate: -3),
        Template(callsign: "DAL456", airline: "Delta", type: "A321", origin: "SFO", destination: "ATL", altitudeMeters: 3_000, speedMS: 120, track: 270, verticalRate: 5),
        Template(callsign: "SWA789", airline: "Southwest", type: "B737", origin: "OAK", destination: "SAN", altitudeMeters: 9_000, speedMS: 200, track: 180, verticalRate: 0),
        Template(callsign: "AAL2003", airline: "American", type: "A319", origin: "DFW", destination: "SFO", altitudeMeters: 2_200, speedMS: 110, track: 300, verticalRate: -2),
        Template(callsign: "ACA761", airline: "Air Canada", type: "B38M", origin: "YUL", destination: "SFO", altitudeMeters: 480, speedMS: 76, track: 270, verticalRate: -4),
        Template(callsign: "ASA512", airline: "Alaska", type: "B739", origin: "SEA", destination: "SFO", altitudeMeters: 6_500, speedMS: 185, track: 225, verticalRate: -1),
        Template(callsign: "JBU284", airline: "JetBlue", type: "A320", origin: "JFK", destination: "SFO", altitudeMeters: 10_000, speedMS: 210, track: 260, verticalRate: 0),
        Template(callsign: "FFT901", airline: "Frontier", type: "A20N", origin: "DEN", destination: "SFO", altitudeMeters: 8_200, speedMS: 195, track: 245, verticalRate: -2),
        Template(callsign: "NKS441", airline: "Spirit", type: "A320", origin: "LAS", destination: "OAK", altitudeMeters: 7_800, speedMS: 190, track: 290, verticalRate: 1),
        Template(callsign: "BAW287", airline: "British Airways", type: "B789", origin: "LHR", destination: "SFO", altitudeMeters: 3_500, speedMS: 95, track: 85, verticalRate: -3),
        Template(callsign: "DLH454", airline: "Lufthansa", type: "A359", origin: "MUC", destination: "SFO", altitudeMeters: 4_100, speedMS: 102, track: 95, verticalRate: -2),
        Template(callsign: "RYR42K", airline: "Ryanair", type: "B738", origin: "DUB", destination: "STN", altitudeMeters: 11_000, speedMS: 220, track: 120, verticalRate: 0),
        Template(callsign: "FDX1802", airline: "FedEx", type: "B763", origin: "MEM", destination: "OAK", altitudeMeters: 5_400, speedMS: 175, track: 310, verticalRate: 0),
        Template(callsign: "UPS540", airline: "UPS", type: "B752", origin: "SDF", destination: "SFO", altitudeMeters: 4_800, speedMS: 168, track: 275, verticalRate: -1),
        Template(callsign: "SKW3456", airline: "SkyWest", type: "E75L", origin: "SFO", destination: "SMF", altitudeMeters: 1_800, speedMS: 88, track: 15, verticalRate: 6),
        Template(callsign: "ENY4123", airline: "Envoy", type: "E170", origin: "LAX", destination: "SFO", altitudeMeters: 2_600, speedMS: 105, track: 330, verticalRate: 3),
        Template(callsign: "N882WR", airline: "Private", type: "C172", origin: nil, destination: nil, altitudeMeters: 900, speedMS: 45, track: 200, verticalRate: 0),
        Template(callsign: "DAL2112", airline: "Delta", type: "B752", origin: "ATL", destination: "SFO", altitudeMeters: 11_500, speedMS: 230, track: 280, verticalRate: 0),
        Template(callsign: "UAL2841", airline: "United", type: "B739", origin: "ORD", destination: "SFO", altitudeMeters: 10_200, speedMS: 215, track: 265, verticalRate: -1),
        Template(callsign: "SWA1847", airline: "Southwest", type: "B38M", origin: "PHX", destination: "SFO", altitudeMeters: 9_500, speedMS: 205, track: 300, verticalRate: 0),
        Template(callsign: "ASA892", airline: "Alaska", type: "B39M", origin: "PDX", destination: "SFO", altitudeMeters: 7_200, speedMS: 188, track: 250, verticalRate: 2),
        Template(callsign: "JBU615", airline: "JetBlue", type: "A321", origin: "BOS", destination: "SFO", altitudeMeters: 11_800, speedMS: 235, track: 270, verticalRate: 0),
        Template(callsign: "AAL158", airline: "American", type: "B788", origin: "MIA", destination: "SFO", altitudeMeters: 12_000, speedMS: 240, track: 285, verticalRate: 0),
        Template(callsign: "FDX3701", airline: "FedEx", type: "A306", origin: "IND", destination: "OAK", altitudeMeters: 8_900, speedMS: 198, track: 255, verticalRate: 0)
    ]

    func fetchAircraft(near coordinate: CLLocationCoordinate2D, radiusKm: Double) async throws -> [Aircraft] {
        let now = Date()
        if radiusKm.isInfinite {
            return worldwideFleet(at: now)
        }

        let radiusMeters = radiusKm * 1000
        return Self.fleet.enumerated().compactMap { index, template in
            let bearing = Double(index) * (360.0 / Double(Self.fleet.count)) + 12
            let distance = 4_000 + Double(index % 7) * 11_000
            guard distance <= radiusMeters else { return nil }

            let position = GeoMath.destinationCoordinate(
                from: coordinate,
                bearingDegrees: bearing,
                distanceMeters: distance
            )

            return makeAircraft(index: index, template: template, position: position, timestamp: now)
        }
    }

    private func worldwideFleet(at timestamp: Date) -> [Aircraft] {
        Self.fleet.enumerated().map { index, template in
            let hub = Self.hubs[index % Self.hubs.count]
            let bearing = Double(index) * 37 + 15
            let distance = 8_000 + Double(index % 5) * 6_000
            let position = GeoMath.destinationCoordinate(
                from: CLLocationCoordinate2D(latitude: hub.latitude, longitude: hub.longitude),
                bearingDegrees: bearing,
                distanceMeters: distance
            )
            return makeAircraft(index: index, template: template, position: position, timestamp: timestamp)
        }
    }

    private func makeAircraft(
        index: Int,
        template: Template,
        position: CLLocationCoordinate2D,
        timestamp: Date
    ) -> Aircraft {
        Aircraft(
            icao24: String(format: "mock%02x", index),
            callsign: template.callsign,
            latitude: position.latitude,
            longitude: position.longitude,
            barometricAltitudeMeters: template.altitudeMeters,
            geometricAltitudeMeters: template.altitudeMeters,
            groundSpeedMetersPerSecond: template.speedMS,
            trueTrackDegrees: template.track,
            verticalRateMetersPerSecond: template.verticalRate,
            aircraftType: template.type,
            registration: index % 3 == 0 ? nil : "N\(10000 + index)",
            airline: template.airline,
            origin: template.origin,
            destination: template.destination,
            isOnGround: false,
            lastUpdated: timestamp
        )
    }
}
