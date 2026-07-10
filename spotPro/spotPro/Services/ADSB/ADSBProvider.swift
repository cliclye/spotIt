import CoreLocation
import Foundation

protocol ADSBProvider: Sendable {
    var providerName: String { get }
    func fetchAircraft(near coordinate: CLLocationCoordinate2D, radiusKm: Double) async throws -> [Aircraft]
}
