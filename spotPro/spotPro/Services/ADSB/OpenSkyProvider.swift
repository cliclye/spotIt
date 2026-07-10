import CoreLocation
import Foundation

struct OpenSkyProvider: ADSBProvider {
    let providerName = "OpenSky"
    private let session: URLSession
    private let enricher: ADSBEnricher

    init(session: URLSession? = nil, enricher: ADSBEnricher = NoOpADSBEnricher()) {
        self.session = session ?? ADSBURLSession.shared
        self.enricher = enricher
    }

    func fetchAircraft(near coordinate: CLLocationCoordinate2D, radiusKm: Double) async throws -> [Aircraft] {
        let worldwide = radiusKm.isInfinite

        var components = URLComponents(string: "https://opensky-network.org/api/states/all")!
        if !worldwide {
            let bbox = boundingBox(center: coordinate, radiusKm: radiusKm)
            components.queryItems = [
                URLQueryItem(name: "lamin", value: String(bbox.minLat)),
                URLQueryItem(name: "lomin", value: String(bbox.minLon)),
                URLQueryItem(name: "lamax", value: String(bbox.maxLat)),
                URLQueryItem(name: "lomax", value: String(bbox.maxLon))
            ]
        }

        guard let url = components.url else {
            throw ADSBProviderError.invalidURL
        }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else {
            throw ADSBProviderError.badResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw ADSBProviderError.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(OpenSkyResponse.self, from: data)
        let now = Date()
        var aircraft = (decoded.states ?? []).compactMap { state -> Aircraft? in
            mapState(state, timestamp: now)
        }

        if !worldwide {
            aircraft = aircraft.filter { ac in
                GeoMath.haversineDistanceMeters(from: coordinate, to: ac.coordinate) <= radiusKm * 1000
            }
        }

        return await enricher.enrich(aircraft)
    }

    private func mapState(_ state: [JSONValue?], timestamp: Date) -> Aircraft? {
        guard state.count > 11,
              let icao = state[0]?.stringValue,
              let lat = state[6]?.doubleValue,
              let lon = state[5]?.doubleValue else {
            return nil
        }

        return Aircraft(
            icao24: icao.lowercased(),
            callsign: state[1]?.stringValue?.trimmingCharacters(in: .whitespaces),
            latitude: lat,
            longitude: lon,
            barometricAltitudeMeters: state[7]?.doubleValue,
            geometricAltitudeMeters: state.count > 13 ? state[13]?.doubleValue : nil,
            groundSpeedMetersPerSecond: state[9]?.doubleValue,
            trueTrackDegrees: state[10]?.doubleValue,
            verticalRateMetersPerSecond: state[11]?.doubleValue,
            aircraftType: nil,
            registration: nil,
            airline: nil,
            origin: nil,
            destination: nil,
            isOnGround: state[8]?.boolValue,
            lastUpdated: timestamp
        )
    }

    private func boundingBox(center: CLLocationCoordinate2D, radiusKm: Double) -> (minLat: Double, maxLat: Double, minLon: Double, maxLon: Double) {
        let latDelta = radiusKm / 111.0
        let lonDelta = radiusKm / (111.0 * max(cos(AngleMath.degreesToRadians(center.latitude)), 0.01))
        return (
            minLat: center.latitude - latDelta,
            maxLat: center.latitude + latDelta,
            minLon: center.longitude - lonDelta,
            maxLon: center.longitude + lonDelta
        )
    }
}

private struct OpenSkyResponse: Decodable {
    let states: [[JSONValue?]]?
}

private enum JSONValue: Decodable {
    case string(String)
    case double(Double)
    case int(Int)
    case bool(Bool)
    case null

    var stringValue: String? {
        if case .string(let s) = self { return s }
        return nil
    }

    var doubleValue: Double? {
        switch self {
        case .double(let d): return d
        case .int(let i): return Double(i)
        default: return nil
        }
    }

    var boolValue: Bool? {
        if case .bool(let b) = self { return b }
        return nil
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let d = try? container.decode(Double.self) {
            self = .double(d)
        } else if let i = try? container.decode(Int.self) {
            self = .int(i)
        } else if let b = try? container.decode(Bool.self) {
            self = .bool(b)
        } else {
            self = .null
        }
    }
}
