import CoreLocation
import MapKit

/// Describes the visible map area used for ADS-B queries and on-screen filtering.
struct MapViewportQuery: Equatable, Sendable {
    let center: CLLocationCoordinate2D
    let spanLatitudeDelta: Double
    let spanLongitudeDelta: Double
    let radiusKm: Double

    init(region: MKCoordinateRegion) {
        center = region.center
        spanLatitudeDelta = region.span.latitudeDelta
        spanLongitudeDelta = region.span.longitudeDelta
        radiusKm = Self.radiusKm(for: region)
    }

    func contains(_ coordinate: CLLocationCoordinate2D) -> Bool {
        let minLat = center.latitude - spanLatitudeDelta / 2
        let maxLat = center.latitude + spanLatitudeDelta / 2
        let minLon = center.longitude - spanLongitudeDelta / 2
        let maxLon = center.longitude + spanLongitudeDelta / 2
        return coordinate.latitude >= minLat
            && coordinate.latitude <= maxLat
            && coordinate.longitude >= minLon
            && coordinate.longitude <= maxLon
    }

    static func radiusKm(for region: MKCoordinateRegion) -> Double {
        let latHalfKm = region.span.latitudeDelta * 111.0 / 2
        let lonHalfKm = region.span.longitudeDelta * 111.0
            * max(cos(AngleMath.degreesToRadians(region.center.latitude)), 0.01) / 2
        let diagonalKm = sqrt(latHalfKm * latHalfKm + lonHalfKm * lonHalfKm) * 1.15
        return min(AppConfiguration.mapMaxQueryRadiusKm, max(20, diagonalKm))
    }

    var displayLabel: String {
        if radiusKm >= AppConfiguration.mapMaxQueryRadiusKm - 1 {
            return "Up to \(Int(AppConfiguration.mapMaxQueryRadiusKm)) km · map view"
        }
        return "\(Int(radiusKm)) km · map view"
    }

    static func == (lhs: MapViewportQuery, rhs: MapViewportQuery) -> Bool {
        lhs.center.latitude == rhs.center.latitude
            && lhs.center.longitude == rhs.center.longitude
            && lhs.spanLatitudeDelta == rhs.spanLatitudeDelta
            && lhs.spanLongitudeDelta == rhs.spanLongitudeDelta
            && lhs.radiusKm == rhs.radiusKm
    }
}
