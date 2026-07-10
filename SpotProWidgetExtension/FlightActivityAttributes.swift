import ActivityKit
import Foundation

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
