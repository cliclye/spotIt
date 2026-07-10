import SwiftUI

// MARK: - Segmented mode picker

struct FlightDeckSegmentedControl<T: Hashable & CaseIterable & RawRepresentable>: View where T.RawValue == String {
    @Binding var selection: T
    let titleFor: (T) -> String

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(T.allCases), id: \.self) { item in
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        selection = item
                    }
                } label: {
                    Text(titleFor(item))
                        .font(SpotProTypography.caption())
                        .foregroundStyle(selection == item ? SpotProColors.buttonForeground : SpotProColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background {
                            if selection == item {
                                Capsule().fill(SpotProColors.buttonFill)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background {
            Capsule()
                .fill(SpotProColors.backgroundSecondary)
                .overlay(Capsule().strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5))
        }
    }
}

// MARK: - Route progress strip

struct FlightRouteProgressView: View {
    let origin: String?
    let destination: String?
    var progress: Double = 0.42
    var accent: Color = SpotProColors.accentOrange

    private var originCode: String {
        origin?.trimmingCharacters(in: .whitespaces).uppercased() ?? "—"
    }

    private var destinationCode: String {
        destination?.trimmingCharacters(in: .whitespaces).uppercased() ?? "—"
    }

    var body: some View {
        VStack(spacing: SpotProSpacing.md) {
            HStack(alignment: .top) {
                airportColumn(code: originCode, label: "Origin", alignment: .leading)
                Spacer(minLength: SpotProSpacing.md)
                Image(systemName: "airplane")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accent)
                    .rotationEffect(.degrees(90))
                    .padding(.top, 6)
                Spacer(minLength: SpotProSpacing.md)
                airportColumn(code: destinationCode, label: "Destination", alignment: .trailing)
            }

            GeometryReader { geo in
                let clamped = min(max(progress, 0.04), 0.96)
                let planeX = geo.size.width * clamped
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(SpotProColors.borderSubtle)
                        .frame(height: 3)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [accent.opacity(0.5), accent],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: planeX, height: 3)
                    Image(systemName: "airplane")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(SpotProColors.textPrimary)
                        .shadow(color: accent.opacity(0.6), radius: 4)
                        .offset(x: planeX - 8)
                }
            }
            .frame(height: 14)
        }
    }

    private func airportColumn(code: String, label: String, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(code)
                .font(SpotProTypography.airportCode(22))
                .foregroundStyle(SpotProColors.textPrimary)
            Text(label)
                .font(SpotProTypography.caption())
                .foregroundStyle(SpotProColors.textTertiary)
        }
    }
}

// MARK: - Telemetry row (Dynamic Island / lock screen style)

struct FlightTelemetryBar: View {
    let speed: String
    let altitude: String
    let heading: String
    var trailing: String? = nil
    var accent: Color = SpotProColors.neonGreen

    var body: some View {
        HStack(spacing: SpotProSpacing.lg) {
            telemetryItem(icon: "speedometer", value: speed)
            telemetryItem(icon: "arrow.up.and.down", value: altitude)
            telemetryItem(icon: "location.north.line", value: heading)
            Spacer(minLength: 0)
            if let trailing {
                Text(trailing)
                    .font(SpotProTypography.caption())
                    .foregroundStyle(accent)
            }
        }
    }

    private func telemetryItem(icon: String, value: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(SpotProColors.textMuted)
            Text(value)
                .font(SpotProTypography.telemetry())
                .foregroundStyle(SpotProColors.textPrimary)
        }
    }
}

// MARK: - Flight list card

struct FlightDeckFlightCard: View {
    let aircraft: Aircraft
    var distanceMeters: Double? = nil
    var accent: Color = SpotProColors.neonGreen
    var onTap: (() -> Void)? = nil

    var body: some View {
        Button(action: { onTap?() }) {
            VStack(alignment: .leading, spacing: SpotProSpacing.md) {
                HStack(alignment: .center, spacing: SpotProSpacing.md) {
                    airlineMark
                    VStack(alignment: .leading, spacing: 2) {
                        Text(SpotProFormatters.flightNumber(from: aircraft))
                            .font(SpotProTypography.flightNumber(20))
                            .foregroundStyle(accent)
                        Text(SpotProFormatters.airlineLabel(from: aircraft) ?? aircraft.aircraftType?.uppercased() ?? "Aircraft")
                            .font(SpotProTypography.caption())
                            .foregroundStyle(SpotProColors.textSecondary)
                    }
                    Spacer()
                    if let distanceMeters {
                        Text(SpotProFormatters.distance(distanceMeters))
                            .font(SpotProTypography.mono())
                            .foregroundStyle(SpotProColors.textTertiary)
                    }
                }

                if SpotProFormatters.hasRoute(origin: aircraft.origin, destination: aircraft.destination) {
                    FlightRouteProgressView(
                        origin: aircraft.origin,
                        destination: aircraft.destination,
                        progress: FlightActivitySnapshot.routeProgress(for: aircraft),
                        accent: accent
                    )
                }

                FlightTelemetryBar(
                    speed: SpotProFormatters.speedKnots(aircraft.groundSpeedMetersPerSecond),
                    altitude: SpotProFormatters.altitude(aircraft.barometricAltitudeMeters),
                    heading: SpotProFormatters.heading(aircraft.trueTrackDegrees),
                    accent: accent
                )
            }
            .padding(SpotProSpacing.lg)
            .background {
                RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                    .fill(SpotProColors.backgroundCard)
            }
            .overlay {
                RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                    .strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5)
            }
            .overlay(alignment: .bottom) {
                RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(0), accent.opacity(0.22)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 48)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var airlineMark: some View {
        if let brand = AirlineBranding.brand(for: aircraft), let monogram = brand.monogram {
            Text(monogram)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(accent)
                .frame(width: 40, height: 40)
                .background {
                    Circle()
                        .fill(accent.opacity(0.14))
                        .overlay(Circle().strokeBorder(accent.opacity(0.35), lineWidth: 1))
                }
        } else {
            Image(systemName: "airplane")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 40, height: 40)
                .background(Circle().fill(SpotProColors.pillFill))
        }
    }

    private var routeProgress: Double {
        FlightActivitySnapshot.routeProgress(for: aircraft)
    }
}

// MARK: - Live tracking banner (in-app)

struct LiveTrackingBanner: View {
    let aircraft: Aircraft
    var statusMessage: String
    var accent: Color = SpotProColors.neonGreen
    var onStop: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.md) {
            HStack(spacing: SpotProSpacing.sm) {
                SpotProStatusDot(color: accent, size: 6)
                Text(SpotProFormatters.flightNumber(from: aircraft))
                    .font(SpotProTypography.flightNumber(18))
                    .foregroundStyle(SpotProColors.textPrimary)
                Text(SpotProFormatters.route(origin: aircraft.origin, destination: aircraft.destination))
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textSecondary)
                Spacer(minLength: 0)
                Button(action: onStop) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(SpotProColors.textTertiary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(SpotProColors.pillFill))
                }
                .buttonStyle(.plain)
            }

            FlightRouteProgressView(
                origin: aircraft.origin,
                destination: aircraft.destination,
                progress: FlightActivitySnapshot.routeProgress(for: aircraft),
                accent: accent
            )

            FlightTelemetryBar(
                speed: SpotProFormatters.speedKnots(aircraft.groundSpeedMetersPerSecond),
                altitude: SpotProFormatters.altitude(aircraft.barometricAltitudeMeters),
                heading: SpotProFormatters.heading(aircraft.trueTrackDegrees),
                trailing: statusMessage,
                accent: accent
            )
        }
        .padding(SpotProSpacing.md)
        .background {
            RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                .fill(SpotProColors.backgroundCard)
                .overlay {
                    RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                        .strokeBorder(accent.opacity(0.3), lineWidth: 0.5)
                }
        }
    }
}

/// Compact pill for camera overlay — does not block touches outside its bounds.
struct LiveTrackingPill: View {
    let aircraft: Aircraft
    var accent: Color = SpotProColors.neonGreen
    var onStop: () -> Void

    var body: some View {
        HStack(spacing: SpotProSpacing.sm) {
            SpotProStatusDot(color: accent, size: 6)
            Text(SpotProFormatters.flightNumber(from: aircraft))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(SpotProColors.textPrimary)
            Text(SpotProFormatters.route(origin: aircraft.origin, destination: aircraft.destination))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(accent)
                .lineLimit(1)
            Spacer(minLength: 0)
            Button(action: onStop) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(SpotProColors.textTertiary)
                    .frame(width: 20, height: 20)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, SpotProSpacing.md)
        .padding(.vertical, 8)
        .background {
            Capsule()
                .fill(Color.black.opacity(0.72))
                .overlay(Capsule().strokeBorder(accent.opacity(0.35), lineWidth: 0.5))
        }
    }
}

// MARK: - Quick action tile

struct FlightDeckActionTile: View {
    let title: String
    let subtitle: String
    let icon: String
    var accent: Color = SpotProColors.neonGreen

    var body: some View {
        HStack(spacing: SpotProSpacing.lg) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(accent.opacity(0.14))
                    .frame(width: 52, height: 52)
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(accent)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(SpotProTypography.headline())
                    .foregroundStyle(SpotProColors.textPrimary)
                Text(subtitle)
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textSecondary)
                    .multilineTextAlignment(.leading)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(SpotProColors.textTertiary)
        }
        .padding(SpotProSpacing.lg)
        .background {
            RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                .fill(SpotProColors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                .strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5)
        }
    }
}
