import SwiftUI

struct AircraftLabelView: View {
    let tracked: TrackedAircraft
    var compact: Bool = false
    var minimal: Bool = false

    private var aircraft: Aircraft { tracked.aircraft }
    private var brand: AirlineBrand? { AirlineBranding.brand(for: aircraft) }
    private var accent: Color { AirlineBranding.accentColor(for: aircraft, confidence: tracked.confidence) }

    private var hasRoute: Bool {
        SpotProFormatters.hasRoute(origin: aircraft.origin, destination: aircraft.destination)
    }

    var body: some View {
        if compact {
            compactLabel
        } else if minimal {
            minimalLabel
        } else {
            fullLabel
        }
    }

    // MARK: - Minimal leader card (default compact overlay mode)

    private var minimalLabel: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.xs) {
            HStack(spacing: SpotProSpacing.sm) {
                if let monogram = brand?.monogram {
                    airlineMonogram(monogram)
                }
                Text(SpotProFormatters.flightNumber(from: aircraft))
                    .font(SpotProTypography.flightNumber(20))
                    .foregroundStyle(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            if hasRoute {
                Text(SpotProFormatters.route(origin: aircraft.origin, destination: aircraft.destination))
                    .font(SpotProTypography.caption())
                    .fontWeight(.semibold)
                    .foregroundStyle(SpotProColors.textSecondary)
                    .lineLimit(1)
            }

            HStack(spacing: SpotProSpacing.md) {
                metricItem(icon: "arrow.up.and.down", value: SpotProFormatters.altitude(aircraft.barometricAltitudeMeters))
                metricItem(icon: "wind", value: SpotProFormatters.speedKnots(aircraft.groundSpeedMetersPerSecond))
                metricItem(icon: "arrow.right", value: SpotProFormatters.distance(tracked.distanceMeters))
            }
        }
        .frame(minWidth: 160, maxWidth: 220, alignment: .leading)
        .spotProGlassCard(accent: accent, borderAccent: brand?.displayBorder, padding: SpotProSpacing.sm)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    // MARK: - Full glass card

    private var fullLabel: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.sm) {
            HStack(spacing: SpotProSpacing.sm) {
                if let monogram = brand?.monogram {
                    airlineMonogram(monogram)
                }

                if let airline = SpotProFormatters.airlineLabel(from: aircraft) {
                    Text(airline)
                        .spotProPill(foreground: SpotProColors.textSecondary)
                }

                if let type = aircraft.aircraftType, !type.isEmpty {
                    Text(type.uppercased())
                        .spotProPill(foreground: SpotProColors.textTertiary)
                }

                Spacer(minLength: 0)

                if tracked.remainingFlightTime != "—" {
                    Text(tracked.remainingFlightTime)
                        .font(SpotProTypography.caption())
                        .foregroundStyle(SpotProColors.textTertiary)
                }
            }

            Text(SpotProFormatters.flightNumber(from: aircraft))
                .font(SpotProTypography.flightNumber(24))
                .foregroundStyle(SpotProColors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if hasRoute {
                Text(SpotProFormatters.route(origin: aircraft.origin, destination: aircraft.destination))
                    .font(SpotProTypography.body())
                    .fontWeight(.semibold)
                    .foregroundStyle(SpotProColors.textPrimary.opacity(0.9))
                    .lineLimit(1)
            }

            HStack(spacing: SpotProSpacing.lg) {
                metricItem(icon: "arrow.up.and.down", value: SpotProFormatters.altitude(aircraft.barometricAltitudeMeters))
                metricItem(icon: "wind", value: SpotProFormatters.speedKnots(aircraft.groundSpeedMetersPerSecond))
                metricItem(icon: "arrow.right", value: SpotProFormatters.distance(tracked.distanceMeters))
            }
        }
        .frame(minWidth: 200, maxWidth: 260, alignment: .leading)
        .spotProGlassCard(accent: accent, borderAccent: brand?.displayBorder, padding: SpotProSpacing.md)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private func airlineMonogram(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundStyle(SpotProColors.textPrimary)
            .frame(width: 22, height: 22)
            .background {
                Circle()
                    .fill(accent.opacity(0.25))
                    .overlay {
                        Circle()
                            .strokeBorder(accent.opacity(0.6), lineWidth: 0.5)
                    }
            }
    }

    private func metricItem(icon: String, value: String) -> some View {
        HStack(spacing: SpotProSpacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(SpotProColors.textMuted)
            Text(value)
                .font(SpotProTypography.caption())
                .foregroundStyle(SpotProColors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    // MARK: - Compact label (secondary aircraft, debug)

    private var compactLabel: some View {
        HStack(spacing: SpotProSpacing.sm) {
            SpotProStatusDot(color: accent, size: 5)
            Text(SpotProFormatters.flightNumber(from: aircraft))
                .font(SpotProTypography.caption())
                .fontWeight(.semibold)
                .foregroundStyle(SpotProColors.textPrimary)
            if let type = aircraft.aircraftType, !type.isEmpty {
                Text(type.uppercased())
                    .font(SpotProTypography.microCaps())
                    .foregroundStyle(SpotProColors.textTertiary)
            }
        }
        .padding(.horizontal, SpotProSpacing.sm)
        .padding(.vertical, SpotProSpacing.xs)
        .background {
            Capsule()
                .fill(Color.black.opacity(0.65))
        }
        .overlay {
            Capsule()
                .strokeBorder(accent.opacity(0.5), lineWidth: 0.5)
        }
        .shadow(color: accent.opacity(0.35), radius: 6)
    }

    private var accessibilitySummary: String {
        let flight = SpotProFormatters.flightNumber(from: aircraft)
        let alt = SpotProFormatters.altitude(aircraft.barometricAltitudeMeters)
        let speed = SpotProFormatters.speedKnots(aircraft.groundSpeedMetersPerSecond)
        return "\(flight), altitude \(alt), speed \(speed)"
    }
}

#Preview("Minimal Leader") {
    ZStack {
        SpotProColors.backgroundPrimary.ignoresSafeArea()
        AircraftLabelView(tracked: .previewLeader, minimal: true)
    }
    .preferredColorScheme(.dark)
}

#Preview("Full Leader") {
    ZStack {
        SpotProColors.backgroundPrimary.ignoresSafeArea()
        AircraftLabelView(tracked: .previewLeader)
    }
    .preferredColorScheme(.dark)
}

#Preview("Compact") {
    ZStack {
        SpotProColors.backgroundPrimary.ignoresSafeArea()
        AircraftLabelView(tracked: .previewSecondary, compact: true)
    }
    .preferredColorScheme(.dark)
}

// MARK: - Preview helpers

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
                registration: nil,
                airline: "Air Canada",
                origin: "YUL",
                destination: "SFO",
                lastUpdated: Date()
            ),
            screenPoint: CGPoint(x: 200, y: 400),
            confidence: 0.88,
            distanceMeters: 42000,
            relativeBearingDegrees: -8,
            elevationAngleDegrees: 12,
            remainingFlightTime: "26m",
            isLeader: true
        )
    }

    static var previewSecondary: TrackedAircraft {
        TrackedAircraft(
            aircraft: Aircraft(
                icao24: "d4e5f6",
                callsign: "UAL2841",
                latitude: 37.6,
                longitude: -122.1,
                barometricAltitudeMeters: 3000,
                groundSpeedMetersPerSecond: 200,
                trueTrackDegrees: 90,
                verticalRateMetersPerSecond: 0,
                aircraftType: "B738",
                registration: nil,
                airline: "United",
                origin: "LAX",
                destination: "SFO",
                lastUpdated: Date()
            ),
            screenPoint: CGPoint(x: 300, y: 300),
            confidence: 0.42,
            distanceMeters: 15000,
            relativeBearingDegrees: 24,
            elevationAngleDegrees: 5,
            remainingFlightTime: "—",
            isLeader: false
        )
    }
}
