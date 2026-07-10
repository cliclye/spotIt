import SwiftUI

struct DebugOverlayView: View {
    let state: PipelineDebugState
    @Binding var isExpanded: Bool

    var body: some View {
        VStack {
            HStack {
                Spacer()
                debugPanel
                    .frame(maxWidth: isExpanded ? 340 : 200)
            }
            Spacer()
        }
        .padding(SpotProSpacing.lg)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: isExpanded)
    }

    private var debugPanel: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.md) {
            header

            if isExpanded {
                section("ORIENTATION") {
                    row("Sky facing", state.isSkyFacing ? "yes" : "no")
                    row("Look bearing", formatDegrees(state.userPose.lookBearingDegrees))
                    row("Look elevation", formatDegrees(state.userPose.lookElevationDegrees))
                    row("Heading", formatDegrees(state.userPose.headingDegrees))
                    row("Pitch", formatDegrees(state.userPose.pitchDegrees))
                    row("Roll", formatDegrees(state.userPose.rollDegrees))
                    row("Gravity", formatGravity(state.userPose.gravity))
                }

                section("CAMERA") {
                    row("hFOV", String(format: "%.1f°", state.intrinsics.effectiveHorizontalFOV))
                    row("vFOV", String(format: "%.1f°", state.intrinsics.effectiveVerticalFOV))
                    row("Zoom", String(format: "%.2fx", state.intrinsics.zoomFactor))
                    row("Res", "\(Int(state.intrinsics.resolution.width))×\(Int(state.intrinsics.resolution.height))")
                }

                section("PIPELINE") {
                    row("FPS", String(format: "%.0f", state.pipelineFPS))
                    row("In 100 km", "\(state.nearbyAircraftCount)")
                    row("On screen", "\(state.fovFilteredCount)")
                    row("Vision", state.visionStatus.displayText)
                }

                section("ADS-B") {
                    row("Provider", state.adsbProviderName.isEmpty ? "—" : state.adsbProviderName)
                    row("Last poll", formatPollTime(state.adsbLastPoll))
                    if let warning = state.adsbWarning {
                        Text(warning)
                            .font(SpotProTypography.mono())
                            .foregroundStyle(SpotProColors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if !state.candidates.isEmpty {
                    section("CANDIDATES") {
                        ForEach(state.candidates.prefix(4)) { candidate in
                            candidateRow(candidate)
                        }
                    }
                }
            } else {
                compactSummary
            }
        }
        .spotProPanel(padding: SpotProSpacing.md)
        .opacity(0.92)
    }

    private var header: some View {
        HStack {
            Text("DEBUG")
                .font(SpotProTypography.microCaps())
                .foregroundStyle(SpotProColors.textTertiary)
                .tracking(1.2)
            Spacer()
            Button {
                withAnimation { isExpanded.toggle() }
            } label: {
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(SpotProColors.textSecondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(SpotProColors.pillFill))
            }
            .buttonStyle(.plain)
        }
    }

    private var compactSummary: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.xs) {
            row("Sky", state.isSkyFacing ? "facing" : "blocked")
            row("FPS", String(format: "%.0f", state.pipelineFPS))
            row("Aircraft", "\(state.fovFilteredCount)/\(state.nearbyAircraftCount)")
            row("Vision", state.visionStatus.displayText)
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.xs) {
            Text(title)
                .font(SpotProTypography.microCaps())
                .foregroundStyle(SpotProColors.textTertiary)
                .tracking(1.0)
            content()
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(SpotProTypography.caption())
                .foregroundStyle(SpotProColors.textTertiary)
                .frame(width: 72, alignment: .leading)
            Text(value)
                .font(SpotProTypography.mono())
                .foregroundStyle(SpotProColors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
    }

    private func candidateRow(_ candidate: AircraftCandidate) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(candidate.aircraft.icao24.uppercased())
                    .font(SpotProTypography.mono())
                    .foregroundStyle(SpotProColors.textPrimary)
                Spacer()
                Text(String(format: "%.0f%%", candidate.confidence * 100))
                    .font(SpotProTypography.mono())
                    .foregroundStyle(SpotProColors.confidenceAccent(candidate.confidence))
            }
            Text(
                String(
                    format: "brg %.0f° el %.0f° (%.0f, %.0f)",
                    candidate.relativeBearingDegrees,
                    candidate.elevationAngleDegrees,
                    candidate.screenPoint.x,
                    candidate.screenPoint.y
                )
            )
            .font(SpotProTypography.mono())
            .foregroundStyle(SpotProColors.textTertiary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(.vertical, SpotProSpacing.xs)
    }

    private func formatDegrees(_ value: Double) -> String {
        String(format: "%.1f°", value)
    }

    private func formatGravity(_ gravity: GravityVector) -> String {
        String(format: "(%.2f, %.2f, %.2f)", gravity.x, gravity.y, gravity.z)
    }

    private func formatPollTime(_ date: Date?) -> String {
        guard let date else { return "—" }
        let interval = Date().timeIntervalSince(date)
        if interval < 60 {
            return String(format: "%.0fs ago", interval)
        }
        return String(format: "%.0fm ago", interval / 60)
    }
}

#Preview("Expanded") {
    ZStack {
        SpotProColors.backgroundPrimary.ignoresSafeArea()
        DebugOverlayView(state: .preview, isExpanded: .constant(true))
    }
    .preferredColorScheme(.dark)
}

#Preview("Collapsed") {
    ZStack {
        SpotProColors.backgroundPrimary.ignoresSafeArea()
        DebugOverlayView(state: .preview, isExpanded: .constant(false))
    }
    .preferredColorScheme(.dark)
}

private extension PipelineDebugState {
    static var preview: PipelineDebugState {
        PipelineDebugState(
            userPose: UserPose.simulatedSFOApproach(),
            intrinsics: .defaultWide,
            nearbyAircraftCount: 12,
            fovFilteredCount: 3,
            candidates: [],
            pipelineFPS: 58.2,
            visionStatus: .completed(inferenceMs: 42),
            adsbProviderName: "OpenSky",
            adsbLastPoll: Date().addingTimeInterval(-2),
            adsbWarning: nil,
            isSkyFacing: true
        )
    }
}
