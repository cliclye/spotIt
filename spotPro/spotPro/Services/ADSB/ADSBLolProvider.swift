import CoreLocation
import Foundation

/// Community ADS-B feed — ADSBExchange-compatible API, generally more generous than OpenSky anonymous.
/// Docs: https://api.adsb.lol/docs
struct ADSBLolProvider: ADSBProvider {
    let providerName = "adsb.lol"
    private let session: URLSession
    private let enricher: ADSBEnricher

    /// API max radius per request (nautical miles).
    private static let maxRadiusNauticalMiles = 250

    init(session: URLSession? = nil, enricher: ADSBEnricher = NoOpADSBEnricher()) {
        self.session = session ?? ADSBURLSession.shared
        self.enricher = enricher
    }

    func fetchAircraft(near coordinate: CLLocationCoordinate2D, radiusKm: Double) async throws -> [Aircraft] {
        let radiusNm = min(
            Self.maxRadiusNauticalMiles,
            max(5, Int((radiusKm / 1.852).rounded()))
        )

        let lat = String(format: "%.5f", coordinate.latitude)
        let lon = String(format: "%.5f", coordinate.longitude)
        let urlString = "https://api.adsb.lol/v2/point/\(lat)/\(lon)/\(radiusNm)"
        guard let url = URL(string: urlString) else {
            throw ADSBProviderError.invalidURL
        }

        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else {
            throw ADSBProviderError.badResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw ADSBProviderError.httpStatus(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(ADSBLolResponse.self, from: data)
        let now = Date()
        let radiusMeters = radiusKm * 1000
        let aircraft = decoded.ac.compactMap { mapAircraft($0, timestamp: now) }
            .filter {
                GeoMath.haversineDistanceMeters(from: coordinate, to: $0.coordinate) <= radiusMeters
            }
        return await enricher.enrich(aircraft)
    }

    private func mapAircraft(_ item: ADSBLolAircraft, timestamp: Date) -> Aircraft? {
        guard let lat = item.lat, let lon = item.lon else { return nil }

        let (altitudeMeters, onGround) = parseAltitude(item.alt_baro)
        let geometricAltitudeMeters = parseGeometricAltitude(item.alt_geom)
        let speedMps = item.gs.map { $0 * 0.514444 }
        let verticalRateMps = item.baro_rate.map { Double($0) * 0.00508 }

        return Aircraft(
            icao24: item.hex.lowercased(),
            callsign: item.flight?.trimmingCharacters(in: .whitespaces),
            latitude: lat,
            longitude: lon,
            barometricAltitudeMeters: altitudeMeters,
            geometricAltitudeMeters: geometricAltitudeMeters,
            groundSpeedMetersPerSecond: speedMps,
            trueTrackDegrees: item.track,
            verticalRateMetersPerSecond: verticalRateMps,
            aircraftType: item.t,
            registration: item.r,
            airline: nil,
            origin: nil,
            destination: nil,
            isOnGround: onGround,
            lastUpdated: timestamp
        )
    }

    private func parseAltitude(_ value: ADSBLolAltitude?) -> (meters: Double?, onGround: Bool?) {
        guard let value else { return (nil, nil) }
        switch value {
        case .ground:
            return (0, true)
        case .meters(let meters):
            return (meters, meters < 15 ? true : false)
        }
    }

    private func parseGeometricAltitude(_ value: ADSBLolGeometricAltitude?) -> Double? {
        guard let value else { return nil }
        switch value {
        case .meters(let meters):
            return meters
        }
    }
}

private struct ADSBLolResponse: Decodable {
    let ac: [ADSBLolAircraft]
}

private struct ADSBLolAircraft: Decodable {
    let hex: String
    let flight: String?
    let lat: Double?
    let lon: Double?
    let alt_baro: ADSBLolAltitude?
    let alt_geom: ADSBLolGeometricAltitude?
    let gs: Double?
    let track: Double?
    let baro_rate: Int?
    let t: String?
    let r: String?
}

private enum ADSBLolAltitude: Decodable {
    case ground
    case meters(Double)

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let string = try? container.decode(String.self), string.lowercased() == "ground" {
            self = .ground
            return
        }
        if let value = try? container.decode(Double.self) {
            self = .meters(value * 0.3048)
            return
        }
        if let value = try? container.decode(Int.self) {
            self = .meters(Double(value) * 0.3048)
            return
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown altitude")
    }
}

private enum ADSBLolGeometricAltitude: Decodable {
    case meters(Double)

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(Double.self) {
            self = .meters(value * 0.3048)
            return
        }
        if let value = try? container.decode(Int.self) {
            self = .meters(Double(value) * 0.3048)
            return
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown geometric altitude")
    }
}
