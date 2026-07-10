import Foundation

protocol ADSBEnricher: Sendable {
    func enrich(_ aircraft: [Aircraft]) async -> [Aircraft]
}

struct NoOpADSBEnricher: ADSBEnricher {
    func enrich(_ aircraft: [Aircraft]) async -> [Aircraft] {
        aircraft
    }
}
