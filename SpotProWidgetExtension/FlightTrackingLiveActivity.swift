import ActivityKit
import SwiftUI
import WidgetKit

private enum LivePalette {
    static let green = Color(red: 0.22, green: 0.98, blue: 0.48)
    static let muted = Color.white.opacity(0.55)
    static let card = Color(red: 0.08, green: 0.08, blue: 0.09)
}

struct FlightTrackingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FlightActivityAttributes.self) { context in
            lockScreenView(context: context)
                .activityBackgroundTint(LivePalette.card)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    airportBlock(
                        code: context.state.origin,
                        caption: "From",
                        emphasized: false
                    )
                }
                DynamicIslandExpandedRegion(.trailing) {
                    airportBlock(
                        code: context.state.destination,
                        caption: etaCaption(context.state.etaMinutes),
                        emphasized: true
                    )
                }
                DynamicIslandExpandedRegion(.center) {
                    progressIndicator(progress: context.state.progress)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    expandedBottom(context: context)
                }
            } compactLeading: {
                Text(context.state.callsign)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } compactTrailing: {
                Text(context.state.destination)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(LivePalette.green)
            } minimal: {
                Image(systemName: "airplane")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(LivePalette.green)
            }
            .keylineTint(LivePalette.green)
        }
    }

    // MARK: - Lock screen

    @ViewBuilder
    private func lockScreenView(context: ActivityViewContext<FlightActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(context.state.callsign)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer(minLength: 8)
                Text(context.attributes.airlineName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(LivePalette.muted)
                    .lineLimit(1)
            }

            routeRow(context: context, codeSize: 20)

            routeProgressBar(progress: context.state.progress)

            HStack(spacing: 0) {
                telemetryChip(icon: "speedometer", value: "\(context.state.speedKnots) kt")
                Spacer()
                telemetryChip(icon: "arrow.up.and.down", value: formatAltitude(context.state.altitudeFeet))
                Spacer()
                telemetryChip(icon: "location.north.line", value: "\(context.state.headingDegrees)°")
                if let eta = context.state.etaMinutes {
                    Spacer()
                    Text("ETA \(eta)m")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(LivePalette.green)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Dynamic Island expanded

    @ViewBuilder
    private func expandedBottom(context: ActivityViewContext<FlightActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            routeProgressBar(progress: context.state.progress)
            HStack(spacing: 12) {
                telemetryChip(icon: "speedometer", value: "\(context.state.speedKnots) kt")
                telemetryChip(icon: "arrow.up.and.down", value: formatAltitude(context.state.altitudeFeet))
                Spacer(minLength: 0)
                if let eta = context.state.etaMinutes {
                    Text("\(eta)m")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(LivePalette.green)
                }
            }
        }
    }

    @ViewBuilder
    private func routeRow(
        context: ActivityViewContext<FlightActivityAttributes>,
        codeSize: CGFloat
    ) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Text(context.state.origin)
                .font(.system(size: codeSize, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Spacer(minLength: 4)
            Image(systemName: "airplane")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(LivePalette.green)
                .rotationEffect(.degrees(90))
            Spacer(minLength: 4)
            Text(context.state.destination)
                .font(.system(size: codeSize, weight: .bold, design: .rounded))
                .foregroundStyle(LivePalette.green)
        }
    }

    @ViewBuilder
    private func airportBlock(code: String, caption: String, emphasized: Bool) -> some View {
        VStack(alignment: emphasized ? .trailing : .leading, spacing: 1) {
            Text(code)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(emphasized ? LivePalette.green : .white)
            Text(caption)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(LivePalette.muted)
        }
    }

    @ViewBuilder
    private func progressIndicator(progress: Double) -> some View {
        Image(systemName: "airplane")
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(LivePalette.green)
            .rotationEffect(.degrees(90))
    }

    @ViewBuilder
    private func routeProgressBar(progress: Double) -> some View {
        GeometryReader { geo in
            let clamped = min(max(progress, 0.05), 0.95)
            let x = geo.size.width * clamped
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.15))
                    .frame(height: 2)
                Capsule()
                    .fill(LivePalette.green)
                    .frame(width: max(x, 4), height: 2)
                Circle()
                    .fill(Color.white)
                    .frame(width: 6, height: 6)
                    .offset(x: x - 3)
            }
        }
        .frame(height: 6)
    }

    @ViewBuilder
    private func telemetryChip(icon: String, value: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(LivePalette.muted)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    private func formatAltitude(_ feet: Int) -> String {
        if feet >= 10_000 {
            return String(format: "%.0fk ft", Double(feet) / 1000)
        }
        return "\(feet) ft"
    }

    private func etaCaption(_ minutes: Int?) -> String {
        guard let minutes, minutes > 0 else { return "To" }
        return "\(minutes)m"
    }
}
