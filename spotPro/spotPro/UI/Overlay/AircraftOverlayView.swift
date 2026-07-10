import SwiftUI

struct AircraftOverlayView: View {
    let tracked: [TrackedAircraft]
    var resolution: CGSize = CameraIntrinsics.defaultWide.resolution
    var overlayMode: OverlayDisplayMode = .compact
    var showDebugLabels: Bool = false
    var overlayOpacity: Double = 1
    var onSelect: ((TrackedAircraft) -> Void)? = nil

    private var sortedTracked: [TrackedAircraft] {
        tracked.sorted { lhs, rhs in
            if lhs.isLeader != rhs.isLeader { return !lhs.isLeader }
            return lhs.confidence < rhs.confidence
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let scale = scaleFactors(for: geometry.size)
            let screenSize = geometry.size

            ZStack {
                ForEach(sortedTracked) { item in
                    let screenPoint = scaledPoint(item.screenPoint, scale: scale)
                    if isRenderable(screenPoint, in: screenSize, isLeader: item.isLeader) {
                        AircraftMarker(
                            tracked: item,
                            screenPoint: screenPoint,
                            screenSize: screenSize,
                            overlayMode: overlayMode,
                            showDebugLabels: showDebugLabels,
                            onTap: { onSelect?(item) }
                        )
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(overlayOpacity)
        }
        .allowsHitTesting(onSelect != nil && overlayOpacity > 0.15)
    }

    private func scaleFactors(for viewSize: CGSize) -> CGSize {
        guard resolution.width > 0, resolution.height > 0 else {
            return CGSize(width: 1, height: 1)
        }
        return CGSize(
            width: viewSize.width / resolution.width,
            height: viewSize.height / resolution.height
        )
    }

    private func scaledPoint(_ point: CGPoint, scale: CGSize) -> CGPoint {
        CGPoint(x: point.x * scale.width, y: point.y * scale.height)
    }

    private func isRenderable(_ point: CGPoint, in size: CGSize, isLeader: Bool) -> Bool {
        let margin: CGFloat = isLeader ? 180 : 100
        return point.x >= -margin
            && point.x <= size.width + margin
            && point.y >= -margin
            && point.y <= size.height + margin
    }
}

// MARK: - Marker with leader line

private struct AircraftMarker: View {
    let tracked: TrackedAircraft
    let screenPoint: CGPoint
    let screenSize: CGSize
    var overlayMode: OverlayDisplayMode
    var showDebugLabels: Bool
    var onTap: (() -> Void)?

    private var accent: Color {
        AirlineBranding.accentColor(for: tracked.aircraft, confidence: tracked.confidence)
    }

    var body: some View {
        let labelOffset = labelAnchor(for: screenPoint, screen: screenSize)
        let showLeaderLine = tracked.isLeader || overlayMode == .full

        ZStack {
            if showLeaderLine {
                LeaderLine(
                    from: screenPoint,
                    to: labelOffset,
                    color: accent.opacity(tracked.isLeader ? 0.55 : 0.22)
                )
            }

            AircraftDot(color: accent, isLeader: tracked.isLeader)
                .frame(width: tracked.isLeader ? 44 : 30, height: tracked.isLeader ? 44 : 30)
                .contentShape(Circle())
                .position(screenPoint)
                .onTapGesture { onTap?() }

            Group {
                if tracked.isLeader || overlayMode == .full || showDebugLabels {
                    label
                } else {
                    compactCallsign
                }
            }
            .position(labelOffset)
            .contentShape(Rectangle())
            .onTapGesture { onTap?() }
        }
    }

    private var compactCallsign: some View {
        Text(SpotProFormatters.flightNumber(from: tracked.aircraft))
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .foregroundStyle(SpotProColors.textPrimary)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background {
                Capsule()
                    .fill(Color.black.opacity(0.62))
                    .overlay(Capsule().strokeBorder(accent.opacity(0.55), lineWidth: 1))
            }
    }

    @ViewBuilder
    private var label: some View {
        if !tracked.isLeader {
            AircraftLabelView(tracked: tracked, compact: true)
        } else if overlayMode == .compact {
            AircraftLabelView(tracked: tracked, minimal: true)
        } else {
            AircraftLabelView(tracked: tracked, compact: false)
        }
    }

    private func labelAnchor(for point: CGPoint, screen: CGSize) -> CGPoint {
        let verticalOffset: CGFloat = tracked.isLeader
            ? (overlayMode == .compact ? -92 : -116)
            : -40
        let horizontalNudge: CGFloat
        if point.x > screen.width * 0.58 {
            horizontalNudge = -28
        } else if point.x < screen.width * 0.42 {
            horizontalNudge = 28
        } else {
            horizontalNudge = 0
        }

        var anchor = CGPoint(
            x: point.x + horizontalNudge,
            y: point.y + verticalOffset
        )
        anchor.x = min(max(anchor.x, 72), screen.width - 72)
        anchor.y = min(max(anchor.y, 72), screen.height - 48)
        return anchor
    }
}

// MARK: - Glowing aircraft position dot

private struct AircraftDot: View {
    let color: Color
    var isLeader: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(isLeader ? 0.3 : 0.2))
                .frame(width: isLeader ? 30 : 18, height: isLeader ? 30 : 18)
            Circle()
                .fill(color)
                .frame(width: isLeader ? 11 : 7, height: isLeader ? 11 : 7)
                .shadow(color: color.opacity(0.85), radius: isLeader ? 8 : 5)
            Circle()
                .strokeBorder(Color.white.opacity(0.55), lineWidth: 1)
                .frame(width: isLeader ? 11 : 7, height: isLeader ? 11 : 7)
        }
    }
}

// MARK: - Leader line

private struct LeaderLine: View {
    let from: CGPoint
    let to: CGPoint
    let color: Color

    var body: some View {
        Path { path in
            path.move(to: from)
            path.addLine(to: to)
        }
        .stroke(color, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
    }
}

#Preview {
    ZStack {
        SpotProColors.backgroundSecondary.ignoresSafeArea()
        AircraftOverlayView(tracked: [.previewLeader, .previewSecondary], overlayMode: .full)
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
