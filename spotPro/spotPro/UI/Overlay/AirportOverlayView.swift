import SwiftUI

struct AirportOverlayView: View {
    let markers: [AirportMarker]
    var resolution: CGSize = CameraIntrinsics.defaultWide.resolution
    var overlayOpacity: Double = 1

    var body: some View {
        GeometryReader { geometry in
            let scale = scaleFactors(for: geometry.size)
            let screenSize = geometry.size

            ZStack {
                ForEach(markers) { marker in
                    let screenPoint = scaledPoint(marker.screenPoint, scale: scale)
                    if isRenderable(screenPoint, in: screenSize) {
                        AirportMarkerView(marker: marker, screenPoint: screenPoint, screenSize: screenSize)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(overlayOpacity)
        }
        .allowsHitTesting(false)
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

    private func isRenderable(_ point: CGPoint, in size: CGSize) -> Bool {
        let margin: CGFloat = 120
        return point.x >= -margin
            && point.x <= size.width + margin
            && point.y >= -margin
            && point.y <= size.height + margin
    }
}

// MARK: - Single airport marker (world-locked like aircraft)

private struct AirportMarkerView: View {
    let marker: AirportMarker
    let screenPoint: CGPoint
    let screenSize: CGSize

    private var labelAnchor: CGPoint {
        var anchor = CGPoint(x: screenPoint.x, y: screenPoint.y - 52)
        anchor.x = min(max(anchor.x, 56), screenSize.width - 56)
        anchor.y = min(max(anchor.y, 56), screenSize.height - 40)
        return anchor
    }

    var body: some View {
        ZStack {
            LeaderLine(
                from: screenPoint,
                to: labelAnchor,
                color: SpotProColors.accentOrange.opacity(0.45)
            )

            ZStack {
                Circle()
                    .fill(SpotProColors.accentOrange.opacity(0.22))
                    .frame(width: 26, height: 26)
                Image(systemName: "building.2.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(SpotProColors.accentOrange)
                    .shadow(color: SpotProColors.accentOrange.opacity(0.7), radius: 5)
            }
            .position(screenPoint)

            airportLabel
                .position(labelAnchor)
        }
    }

    private var airportLabel: some View {
        VStack(spacing: 2) {
            Text(marker.airport.displayCode)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(SpotProColors.textPrimary)
            Text(marker.airport.city)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(SpotProColors.textSecondary)
                .lineLimit(1)
            Text(SpotProFormatters.distance(marker.distanceMeters))
                .font(.system(size: 9))
                .foregroundStyle(SpotProColors.textTertiary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.black.opacity(0.68))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(SpotProColors.accentOrange.opacity(0.45), lineWidth: 0.5)
                )
        }
    }
}

private struct LeaderLine: View {
    let from: CGPoint
    let to: CGPoint
    let color: Color

    var body: some View {
        Path { path in
            path.move(to: from)
            path.addLine(to: to)
        }
        .stroke(color, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        AirportOverlayView(
            markers: [
                AirportMarker(
                    airport: MajorAirport(
                        icao: "BFI",
                        name: "Boeing Field",
                        city: "Seattle",
                        latitude: 47.53,
                        longitude: -122.30,
                        elevationMeters: 6
                    ),
                    screenPoint: CGPoint(x: 180, y: 520),
                    distanceMeters: 4200,
                    relativeBearingDegrees: -12,
                    relativePitchDegrees: -18
                )
            ]
        )
    }
    .preferredColorScheme(.dark)
}
