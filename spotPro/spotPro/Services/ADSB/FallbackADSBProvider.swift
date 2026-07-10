import CoreLocation
import Foundation

/// Tries a primary community feed first, then falls back to OpenSky when unavailable.
final class FallbackADSBProvider: ADSBProvider, @unchecked Sendable {
    private let primary: ADSBProvider
    private let fallback: ADSBProvider

    private(set) var providerName: String
    private(set) var usedFallbackLastFetch = false
    private(set) var lastPrimaryError: String?

    init(primary: ADSBProvider, fallback: ADSBProvider) {
        self.primary = primary
        self.fallback = fallback
        self.providerName = primary.providerName
    }

    func fetchAircraft(near coordinate: CLLocationCoordinate2D, radiusKm: Double) async throws -> [Aircraft] {
        do {
            let aircraft = try await primary.fetchAircraft(near: coordinate, radiusKm: radiusKm)
            providerName = primary.providerName
            usedFallbackLastFetch = false
            lastPrimaryError = nil
            return aircraft
        } catch {
            lastPrimaryError = error.localizedDescription
            let aircraft = try await fallback.fetchAircraft(near: coordinate, radiusKm: radiusKm)
            providerName = fallback.providerName
            usedFallbackLastFetch = true
            return aircraft
        }
    }
}
