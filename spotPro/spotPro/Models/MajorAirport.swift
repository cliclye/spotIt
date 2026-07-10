import CoreLocation
import Foundation

struct MajorAirport: Equatable, Sendable, Identifiable {
    var id: String { icao }
    let icao: String
    let name: String
    let city: String
    let latitude: Double
    let longitude: Double
    let elevationMeters: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var displayCode: String { icao }
}

enum MajorAirportDatabase {
    private static let allAirports: [MajorAirport] = [
        MajorAirport(icao: "SEA", name: "Seattle-Tacoma Intl", city: "Seattle", latitude: 47.4502, longitude: -122.3088, elevationMeters: 132),
        MajorAirport(icao: "BFI", name: "Boeing Field", city: "Seattle", latitude: 47.5300, longitude: -122.3019, elevationMeters: 6),
        MajorAirport(icao: "PAE", name: "Paine Field", city: "Everett", latitude: 47.9063, longitude: -122.2816, elevationMeters: 184),
        MajorAirport(icao: "SFO", name: "San Francisco Intl", city: "San Francisco", latitude: 37.6213, longitude: -122.3790, elevationMeters: 4),
        MajorAirport(icao: "LAX", name: "Los Angeles Intl", city: "Los Angeles", latitude: 33.9425, longitude: -118.4081, elevationMeters: 38),
        MajorAirport(icao: "SAN", name: "San Diego Intl", city: "San Diego", latitude: 32.7338, longitude: -117.1933, elevationMeters: 5),
        MajorAirport(icao: "PDX", name: "Portland Intl", city: "Portland", latitude: 45.5898, longitude: -122.5951, elevationMeters: 9),
        MajorAirport(icao: "LAS", name: "Harry Reid Intl", city: "Las Vegas", latitude: 36.0840, longitude: -115.1537, elevationMeters: 665),
        MajorAirport(icao: "PHX", name: "Phoenix Sky Harbor", city: "Phoenix", latitude: 33.4373, longitude: -112.0078, elevationMeters: 346),
        MajorAirport(icao: "DEN", name: "Denver Intl", city: "Denver", latitude: 39.8561, longitude: -104.6737, elevationMeters: 1655),
        MajorAirport(icao: "ORD", name: "O'Hare Intl", city: "Chicago", latitude: 41.9742, longitude: -87.9073, elevationMeters: 204),
        MajorAirport(icao: "ATL", name: "Hartsfield-Jackson", city: "Atlanta", latitude: 33.6407, longitude: -84.4277, elevationMeters: 313),
        MajorAirport(icao: "DFW", name: "Dallas/Fort Worth", city: "Dallas", latitude: 32.8998, longitude: -97.0403, elevationMeters: 185),
        MajorAirport(icao: "JFK", name: "John F. Kennedy Intl", city: "New York", latitude: 40.6413, longitude: -73.7781, elevationMeters: 4),
        MajorAirport(icao: "EWR", name: "Newark Liberty", city: "Newark", latitude: 40.6895, longitude: -74.1745, elevationMeters: 5),
        MajorAirport(icao: "BOS", name: "Boston Logan", city: "Boston", latitude: 42.3656, longitude: -71.0096, elevationMeters: 6),
        MajorAirport(icao: "MIA", name: "Miami Intl", city: "Miami", latitude: 25.7959, longitude: -80.2870, elevationMeters: 3),
        MajorAirport(icao: "IAH", name: "George Bush Intl", city: "Houston", latitude: 29.9902, longitude: -95.3368, elevationMeters: 30),
        MajorAirport(icao: "MSP", name: "Minneapolis-St Paul", city: "Minneapolis", latitude: 44.8848, longitude: -93.2223, elevationMeters: 256),
        MajorAirport(icao: "DTW", name: "Detroit Metro", city: "Detroit", latitude: 42.2162, longitude: -83.3554, elevationMeters: 197),
        MajorAirport(icao: "LHR", name: "Heathrow", city: "London", latitude: 51.4700, longitude: -0.4543, elevationMeters: 25),
        MajorAirport(icao: "CDG", name: "Charles de Gaulle", city: "Paris", latitude: 49.0097, longitude: 2.5479, elevationMeters: 119),
        MajorAirport(icao: "FRA", name: "Frankfurt", city: "Frankfurt", latitude: 50.0379, longitude: 8.5622, elevationMeters: 111),
        MajorAirport(icao: "DXB", name: "Dubai Intl", city: "Dubai", latitude: 25.2532, longitude: 55.3657, elevationMeters: 19),
        MajorAirport(icao: "HND", name: "Tokyo Haneda", city: "Tokyo", latitude: 35.5494, longitude: 139.7798, elevationMeters: 6),
        MajorAirport(icao: "NRT", name: "Narita Intl", city: "Tokyo", latitude: 35.7720, longitude: 140.3929, elevationMeters: 41),
        MajorAirport(icao: "SIN", name: "Changi", city: "Singapore", latitude: 1.3644, longitude: 103.9915, elevationMeters: 7),
        MajorAirport(icao: "SYD", name: "Sydney Kingsford Smith", city: "Sydney", latitude: -33.9399, longitude: 151.1753, elevationMeters: 6),
        MajorAirport(icao: "YVR", name: "Vancouver Intl", city: "Vancouver", latitude: 49.1967, longitude: -123.1815, elevationMeters: 4),
        MajorAirport(icao: "YYZ", name: "Toronto Pearson", city: "Toronto", latitude: 43.6777, longitude: -79.6248, elevationMeters: 173),
        MajorAirport(icao: "PHL", name: "Philadelphia Intl", city: "Philadelphia", latitude: 39.8744, longitude: -75.2424, elevationMeters: 11),
        MajorAirport(icao: "IAD", name: "Dulles Intl", city: "Washington", latitude: 38.9531, longitude: -77.4565, elevationMeters: 95),
        MajorAirport(icao: "DCA", name: "Reagan National", city: "Washington", latitude: 38.8512, longitude: -77.0402, elevationMeters: 5),
        MajorAirport(icao: "CLT", name: "Charlotte Douglas", city: "Charlotte", latitude: 35.2144, longitude: -80.9473, elevationMeters: 234),
        MajorAirport(icao: "MCO", name: "Orlando Intl", city: "Orlando", latitude: 28.4312, longitude: -81.3081, elevationMeters: 29),
        MajorAirport(icao: "FLL", name: "Fort Lauderdale", city: "Fort Lauderdale", latitude: 26.0742, longitude: -80.1506, elevationMeters: 3),
        MajorAirport(icao: "SLC", name: "Salt Lake City Intl", city: "Salt Lake City", latitude: 40.7899, longitude: -111.9791, elevationMeters: 1288),
        MajorAirport(icao: "AUS", name: "Austin-Bergstrom", city: "Austin", latitude: 30.1975, longitude: -97.6664, elevationMeters: 165),
        MajorAirport(icao: "BNA", name: "Nashville Intl", city: "Nashville", latitude: 36.1263, longitude: -86.6774, elevationMeters: 183),
        MajorAirport(icao: "STL", name: "St. Louis Lambert", city: "St. Louis", latitude: 38.7487, longitude: -90.3700, elevationMeters: 184),
        MajorAirport(icao: "HNL", name: "Daniel K. Inouye Intl", city: "Honolulu", latitude: 21.3187, longitude: -157.9225, elevationMeters: 4),
        MajorAirport(icao: "AMS", name: "Schiphol", city: "Amsterdam", latitude: 52.3105, longitude: 4.7683, elevationMeters: -3),
        MajorAirport(icao: "MUC", name: "Munich", city: "Munich", latitude: 48.3538, longitude: 11.7861, elevationMeters: 453),
        MajorAirport(icao: "ICN", name: "Incheon Intl", city: "Seoul", latitude: 37.4602, longitude: 126.4407, elevationMeters: 23),
        MajorAirport(icao: "HKG", name: "Hong Kong Intl", city: "Hong Kong", latitude: 22.3080, longitude: 113.9185, elevationMeters: 8)
    ]

    /// Major airports within `maxDistanceMeters`, nearest first.
    static func airports(
        near coordinate: CLLocationCoordinate2D,
        maxDistanceMeters: Double = 120_000,
        limit: Int = 8
    ) -> [MajorAirport] {
        allAirports
            .map { airport -> (MajorAirport, Double) in
                (airport, GeoMath.haversineDistanceMeters(from: coordinate, to: airport.coordinate))
            }
            .filter { $0.1 <= maxDistanceMeters }
            .sorted { $0.1 < $1.1 }
            .prefix(limit)
            .map(\.0)
    }

    /// Nearest major airport within `maxDistanceMeters` of the user.
    static func nearest(to coordinate: CLLocationCoordinate2D, maxDistanceMeters: Double = 120_000) -> MajorAirport? {
        airports(near: coordinate, maxDistanceMeters: maxDistanceMeters, limit: 1).first
    }

    static func airport(forICAO code: String) -> MajorAirport? {
        let normalized = code.trimmingCharacters(in: .whitespaces).uppercased()
        return allAirports.first { $0.icao.uppercased() == normalized }
    }
}

struct AirportMarker: Equatable, Sendable, Identifiable {
    var id: String { airport.icao }
    let airport: MajorAirport
    let screenPoint: CGPoint
    let distanceMeters: Double
    let relativeBearingDegrees: Double
    let relativePitchDegrees: Double
}
