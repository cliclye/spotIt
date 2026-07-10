import SwiftUI

struct AircraftDetailSheet: View {
    let context: AircraftDetailContext
    @EnvironmentObject private var trackedFlightManager: TrackedFlightManager
    @Environment(\.dismiss) private var dismiss

    init(context: AircraftDetailContext) {
        self.context = context
    }

    init(tracked: TrackedAircraft) {
        self.context = AircraftDetailContext.from(tracked: tracked)
    }

    private var aircraft: Aircraft { context.aircraft }
    private var accent: Color { AirlineBranding.accentColor(for: aircraft, confidence: context.confidence ?? 1) }
    private var isPinned: Bool { trackedFlightManager.pinnedAircraft?.id == aircraft.id }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: SpotProSpacing.lg) {
                    AircraftDetailContentView(context: context)

                    trackButton
                }
                .padding(SpotProSpacing.lg)
                .padding(.bottom, SpotProSpacing.xxl)
            }
            .background(SpotProColors.backgroundPrimary)
            .navigationTitle("Flight")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(SpotProTypography.body())
                        .foregroundStyle(SpotProColors.textPrimary)
                }
            }
        }
        .presentationBackground(SpotProColors.backgroundPrimary)
        .preferredColorScheme(.dark)
    }

    private var trackButton: some View {
        Button {
            Task {
                if isPinned {
                    await trackedFlightManager.stopTracking()
                } else {
                    await trackedFlightManager.startTracking(aircraft)
                }
            }
        } label: {
            HStack(spacing: SpotProSpacing.sm) {
                Image(systemName: isPinned ? "stop.circle.fill" : "dot.radiowaves.left.and.right")
                    .font(.system(size: 16, weight: .semibold))
                VStack(alignment: .leading, spacing: 2) {
                    Text(isPinned ? "Stop Dynamic Island tracking" : "Track in Dynamic Island")
                        .font(SpotProTypography.headline())
                    Text(isPinned ? "Live Activity will end" : "Pin this flight to your lock screen & island")
                        .font(SpotProTypography.caption())
                        .foregroundStyle(
                            isPinned
                                ? SpotProColors.textSecondary
                                : SpotProColors.buttonForeground.opacity(0.72)
                        )
                }
                Spacer()
                if isPinned {
                    SpotProStatusDot(color: accent, size: 8)
                }
            }
            .foregroundStyle(isPinned ? SpotProColors.textPrimary : SpotProColors.buttonForeground)
            .padding(SpotProSpacing.lg)
            .background {
                RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                    .fill(isPinned ? SpotProColors.backgroundCard : accent)
            }
            .overlay {
                RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                    .strokeBorder(isPinned ? accent.opacity(0.5) : Color.clear, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    Color.black
        .sheet(isPresented: .constant(true)) {
            AircraftDetailSheet(tracked: .previewLeader)
                .environmentObject(TrackedFlightManager())
                .presentationDetents([.medium, .large])
        }
        .preferredColorScheme(.dark)
}

private extension TrackedAircraft {
    static var previewLeader: TrackedAircraft {
        TrackedAircraft(
            aircraft: Aircraft(
                icao24: "a1b2c3",
                callsign: "ACA761",
                latitude: 37.5,
                longitude: -122.2,
                barometricAltitudeMeters: 480,
                groundSpeedMetersPerSecond: 76,
                trueTrackDegrees: 270,
                verticalRateMetersPerSecond: -5,
                aircraftType: "B38M",
                registration: "N123UA",
                airline: "Air Canada",
                origin: "YUL",
                destination: "SFO",
                lastUpdated: Date()
            ),
            screenPoint: .zero,
            confidence: 0.88,
            distanceMeters: 42000,
            relativeBearingDegrees: -12,
            elevationAngleDegrees: 8,
            remainingFlightTime: "26m",
            isLeader: true
        )
    }
}
