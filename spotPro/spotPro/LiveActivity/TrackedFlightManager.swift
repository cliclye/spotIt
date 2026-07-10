import ActivityKit
import Foundation

@MainActor
final class TrackedFlightManager: ObservableObject {
    @Published private(set) var pinnedAircraft: Aircraft?
    @Published private(set) var isLiveActivityActive = false
    @Published private(set) var statusMessage = "Tracking live position"
    @Published private(set) var recentHistory: [Aircraft] = []

    private var activity: Activity<FlightActivityAttributes>?

    var isTracking: Bool { pinnedAircraft != nil }

    func startTracking(_ aircraft: Aircraft) async {
        pinnedAircraft = aircraft
        addToHistory(aircraft)
        statusMessage = trackingStatus(for: aircraft)
        await startLiveActivity(for: aircraft)
    }

    func stopTracking() async {
        pinnedAircraft = nil
        await endLiveActivity()
    }

    func updateIfPinned(with aircraft: Aircraft) async {
        guard let pinned = pinnedAircraft, pinned.id == aircraft.id else { return }
        pinnedAircraft = aircraft
        statusMessage = trackingStatus(for: aircraft)
        await updateLiveActivity(with: aircraft)
    }

    func updateIfPinned(from aircraftList: [Aircraft]) async {
        guard let pinned = pinnedAircraft,
              let updated = aircraftList.first(where: { $0.id == pinned.id }) else { return }
        await updateIfPinned(with: updated)
    }

    private func trackingStatus(for aircraft: Aircraft) -> String {
        if let dest = aircraft.destination, !dest.isEmpty {
            return "En route to \(dest.uppercased())"
        }
        if let vr = aircraft.verticalRateMetersPerSecond, abs(vr) > 2 {
            return vr > 0 ? "Climbing" : "Descending"
        }
        return "Tracking live position"
    }

    private func addToHistory(_ aircraft: Aircraft) {
        recentHistory.removeAll { $0.id == aircraft.id }
        recentHistory.insert(aircraft, at: 0)
        if recentHistory.count > 12 {
            recentHistory = Array(recentHistory.prefix(12))
        }
    }

    // MARK: - Live Activity

    private func startLiveActivity(for aircraft: Aircraft) async {
        await endLiveActivity()
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            isLiveActivityActive = false
            return
        }

        let attributes = FlightActivityAttributes(
            airlineName: SpotProFormatters.airlineLabel(from: aircraft) ?? "Aircraft",
            icao24: aircraft.icao24
        )
        let state = FlightActivitySnapshot.contentState(
            for: aircraft,
            statusMessage: statusMessage
        )

        do {
            activity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: Date().addingTimeInterval(120)),
                pushType: nil
            )
            isLiveActivityActive = activity != nil
        } catch {
            isLiveActivityActive = false
        }
    }

    private func updateLiveActivity(with aircraft: Aircraft) async {
        guard let activity else { return }
        let state = FlightActivitySnapshot.contentState(
            for: aircraft,
            statusMessage: statusMessage
        )
        await activity.update(
            .init(state: state, staleDate: Date().addingTimeInterval(120))
        )
    }

    private func endLiveActivity() async {
        guard let activity else {
            isLiveActivityActive = false
            return
        }
        let finalState = activity.content.state
        await activity.end(.init(state: finalState, staleDate: nil), dismissalPolicy: .immediate)
        self.activity = nil
        isLiveActivityActive = false
    }
}
