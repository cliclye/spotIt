import CoreLocation
import MapKit
import SwiftUI

private enum MapDisplayMode: String, CaseIterable {
    case map
    case list

    var label: String {
        switch self {
        case .map: return "Map"
        case .list: return "List"
        }
    }
}

struct MapTrackerView: View {
    let aircraft: [Aircraft]
    let userCoordinate: CLLocationCoordinate2D?
    var selectedAircraft: Aircraft?
    var selectedTrail: [AircraftTrailPoint] = []
    var providerName: String
    var scopeLabel: String
    var lastUpdated: Date?
    var statusMessage: String?
    var isLoadingAircraft: Bool = false
    var onSelect: (Aircraft) -> Void
    var onTrack: ((Aircraft) -> Void)? = nil
    var onViewportChange: (MKCoordinateRegion) -> Void

    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var visibleRegion: MKCoordinateRegion?
    @State private var hasSetInitialCamera = false
    @State private var followUserLocation = true
    @State private var displayMode: MapDisplayMode = .map

    private var visibleAircraft: [Aircraft] {
        guard let visibleRegion else { return aircraft }
        return aircraft.filter { visibleRegion.contains($0.coordinate) }
    }

    private func trailCoordinates(for aircraft: Aircraft) -> [CLLocationCoordinate2D] {
        var coords = selectedTrail.map(\.coordinate)
        let current = aircraft.coordinate
        if let last = coords.last {
            let moved = GeoMath.haversineDistanceMeters(from: last, to: current) > 5
            if moved { coords.append(current) }
        } else {
            coords.append(current)
        }
        return coords
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if displayMode == .map {
                mapLayer
            } else {
                listLayer
            }

            VStack(spacing: SpotProSpacing.md) {
                modePicker
                    .padding(.horizontal, SpotProSpacing.lg)

                if displayMode == .map {
                    summaryBar
                        .opacity(selectedAircraft == nil ? 1 : 0)
                        .allowsHitTesting(selectedAircraft == nil)
                }
            }
            .padding(.bottom, SpotProSpacing.xl)
        }
        .overlay(alignment: .topTrailing) {
            if displayMode == .map {
                recenterButton
                    .padding(.top, 56)
                    .padding(.trailing, SpotProSpacing.lg)
            }
        }
        .background(SpotProColors.backgroundPrimary)
        .onAppear {
            guard !hasSetInitialCamera else { return }
            let region = initialRegion()
            visibleRegion = region
            applyCamera(region, animated: false)
            hasSetInitialCamera = true
            onViewportChange(region)
        }
        .onChange(of: userCoordinate?.latitude) { _, _ in
            guard followUserLocation, let userCoordinate else { return }
            let region = region(center: userCoordinate, span: 2.5)
            visibleRegion = region
            applyCamera(region, animated: true)
            onViewportChange(region)
        }
        .onChange(of: selectedAircraft?.id) { _, newID in
            guard let aircraft = selectedAircraft, newID != nil else { return }
            displayMode = .map
            let region = region(center: aircraft.coordinate, span: 0.45)
            visibleRegion = region
            applyCamera(region, animated: true)
            followUserLocation = false
            onViewportChange(region)
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: selectedAircraft?.id)
        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: displayMode)
    }

    private var modePicker: some View {
        FlightDeckSegmentedControl(selection: $displayMode) { $0.label }
    }

    private var listLayer: some View {
        ScrollView {
            VStack(spacing: SpotProSpacing.md) {
                listHeader
                    .padding(.top, SpotProSpacing.sm)

                if visibleAircraft.isEmpty {
                    emptyListState
                } else {
                    ForEach(visibleAircraft) { ac in
                        FlightDeckFlightCard(
                            aircraft: ac,
                            distanceMeters: distance(to: ac),
                            accent: AirlineBranding.accentColor(for: ac, confidence: 1)
                        ) {
                            onSelect(ac)
                        }
                    }
                }
            }
            .padding(.horizontal, SpotProSpacing.lg)
            .padding(.bottom, 120)
        }
    }

    private var listHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(aircraft.count) flights loaded")
                    .font(SpotProTypography.headline())
                    .foregroundStyle(SpotProColors.textPrimary)
                Text("\(providerName) · \(scopeLabel)")
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textSecondary)
            }
            Spacer()
            if let lastUpdated {
                Text(lastUpdated, style: .time)
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textTertiary)
            }
        }
    }

    private var emptyListState: some View {
        VStack(spacing: SpotProSpacing.md) {
            Image(systemName: "airplane.departure")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(SpotProColors.textTertiary)
            Text(statusMessage ?? "Pan the map or wait for traffic in this area.")
                .font(SpotProTypography.body())
                .foregroundStyle(SpotProColors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, SpotProSpacing.xxl)
    }

    private var recenterButton: some View {
        Button {
            followUserLocation = true
            guard let userCoordinate else { return }
            let region = region(center: userCoordinate, span: 2.5)
            visibleRegion = region
            applyCamera(region, animated: true)
            onViewportChange(region)
        } label: {
            Image(systemName: followUserLocation ? "location.fill" : "location")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(followUserLocation ? SpotProColors.neonGreen : SpotProColors.textPrimary)
                .frame(width: 40, height: 40)
                .background {
                    Circle()
                        .fill(SpotProColors.backgroundCard)
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    followUserLocation ? SpotProColors.neonGreen.opacity(0.5) : SpotProColors.border,
                                    lineWidth: 0.5
                                )
                        }
                }
                .shadow(color: SpotProColors.neonGreen.opacity(followUserLocation ? 0.25 : 0), radius: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Recenter on your location")
    }

    private var mapLayer: some View {
        Map(position: $cameraPosition, selection: .constant(nil)) {
            if let userCoordinate {
                Annotation("You", coordinate: userCoordinate) {
                    ZStack {
                        Circle()
                            .fill(SpotProColors.neonGreen.opacity(0.2))
                            .frame(width: 28, height: 28)
                        Circle()
                            .fill(SpotProColors.neonGreen)
                            .frame(width: 10, height: 10)
                            .shadow(color: SpotProColors.neonGreen.opacity(0.8), radius: 6)
                    }
                }
            }

            if let selected = selectedAircraft {
                let trailCoords = trailCoordinates(for: selected)
                if trailCoords.count >= 2 {
                    MapPolyline(coordinates: trailCoords)
                        .stroke(
                            AirlineBranding.accentColor(for: selected, confidence: 1),
                            style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                        )
                    MapPolyline(coordinates: trailCoords)
                        .stroke(
                            SpotProColors.neonGreen.opacity(0.35),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round)
                        )
                }
            }

            ForEach(visibleAircraft) { ac in
                Annotation(ac.callsign ?? ac.icao24.uppercased(), coordinate: ac.coordinate) {
                    MapAircraftMarker(
                        aircraft: ac,
                        isSelected: ac.id == selectedAircraft?.id
                    )
                    .onTapGesture { onSelect(ac) }
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls {
            MapCompass()
            MapScaleView()
        }
        .colorScheme(.dark)
        .onMapCameraChange(frequency: .continuous) { context in
            visibleRegion = context.region
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            followUserLocation = false
            visibleRegion = context.region
            onViewportChange(context.region)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private var summaryBar: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.sm) {
            HStack(spacing: SpotProSpacing.md) {
                SpotProStatusDot(color: SpotProColors.neonGreen, size: 7)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(visibleAircraft.count) in view · \(aircraft.count) loaded")
                        .font(SpotProTypography.headline())
                        .foregroundStyle(SpotProColors.textPrimary)
                    Text("\(providerName) · \(scopeLabel)")
                        .font(SpotProTypography.caption())
                        .foregroundStyle(SpotProColors.textSecondary)
                }
                Spacer()
                if let lastUpdated {
                    Text(lastUpdated, style: .time)
                        .font(SpotProTypography.caption())
                        .foregroundStyle(SpotProColors.textTertiary)
                }
            }

            if let statusMessage, !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if aircraft.isEmpty {
                Text(isLoadingAircraft ? "Fetching aircraft for this map area…" : "Loading aircraft for this map area…")
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textTertiary)
            } else if visibleAircraft.isEmpty {
                Text("Pan or zoom — aircraft load for the visible map area.")
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textTertiary)
            }
        }
        .padding(SpotProSpacing.lg)
        .background {
            RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                .fill(SpotProColors.backgroundCard.opacity(0.95))
                .overlay {
                    RoundedRectangle(cornerRadius: SpotProRadius.card, style: .continuous)
                        .strokeBorder(SpotProColors.neonGreen.opacity(0.2), lineWidth: 0.5)
                }
        }
        .padding(.horizontal, SpotProSpacing.lg)
    }

    private func distance(to aircraft: Aircraft) -> Double? {
        guard let user = userCoordinate else { return nil }
        return GeoMath.haversineDistanceMeters(from: user, to: aircraft.coordinate)
    }

    private func initialRegion() -> MKCoordinateRegion {
        if let userCoordinate {
            return region(center: userCoordinate, span: 2.5)
        }
        let coords = aircraft.map(\.coordinate)
        guard !coords.isEmpty else {
            return region(
                center: CLLocationCoordinate2D(latitude: 37.62, longitude: -122.38),
                span: 2.5
            )
        }
        return regionContaining(coords)
    }

    private func applyCamera(_ region: MKCoordinateRegion, animated: Bool) {
        if animated {
            withAnimation { cameraPosition = .region(region) }
        } else {
            cameraPosition = .region(region)
        }
    }

    private func region(center: CLLocationCoordinate2D, span: Double) -> MKCoordinateRegion {
        MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
        )
    }

    private func regionContaining(_ coordinates: [CLLocationCoordinate2D]) -> MKCoordinateRegion {
        let lats = coordinates.map(\.latitude)
        let lons = coordinates.map(\.longitude)
        let minLat = lats.min() ?? 0
        let maxLat = lats.max() ?? 0
        let minLon = lons.min() ?? 0
        let maxLon = lons.max() ?? 0
        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.08, (maxLat - minLat) * 1.4),
            longitudeDelta: max(0.08, (maxLon - minLon) * 1.4)
        )
        return MKCoordinateRegion(center: center, span: span)
    }
}

// MARK: - Marker

private struct MapAircraftMarker: View {
    let aircraft: Aircraft
    let isSelected: Bool

    private var accent: Color {
        AirlineBranding.accentColor(for: aircraft, confidence: 1)
    }

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: "airplane")
                .font(.system(size: isSelected ? 16 : 12, weight: .semibold))
                .foregroundStyle(isSelected ? SpotProColors.neonGreen : SpotProColors.textPrimary.opacity(0.85))
                .rotationEffect(.degrees(aircraft.trueTrackDegrees ?? 0))
                .shadow(color: isSelected ? SpotProColors.neonGreen.opacity(0.9) : .clear, radius: 8)
            if isSelected {
                Text(SpotProFormatters.flightNumber(from: aircraft))
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(SpotProColors.textPrimary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(SpotProColors.backgroundCard))
                    .overlay(Capsule().strokeBorder(SpotProColors.neonGreen.opacity(0.4), lineWidth: 0.5))
            }
        }
    }
}

private extension MKCoordinateRegion {
    func contains(_ coordinate: CLLocationCoordinate2D) -> Bool {
        let minLat = center.latitude - span.latitudeDelta / 2
        let maxLat = center.latitude + span.latitudeDelta / 2
        let minLon = center.longitude - span.longitudeDelta / 2
        let maxLon = center.longitude + span.longitudeDelta / 2
        return coordinate.latitude >= minLat
            && coordinate.latitude <= maxLat
            && coordinate.longitude >= minLon
            && coordinate.longitude <= maxLon
    }
}

#Preview {
    MapTrackerView(
        aircraft: [],
        userCoordinate: CLLocationCoordinate2D(latitude: 37.62, longitude: -122.38),
        selectedAircraft: nil,
        providerName: "Mock",
        scopeLabel: "Map view",
        lastUpdated: Date(),
        statusMessage: nil,
        onSelect: { _ in },
        onViewportChange: { _ in }
    )
    .preferredColorScheme(.dark)
}
