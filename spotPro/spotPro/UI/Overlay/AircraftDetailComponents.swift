import CoreLocation
import SwiftUI

// MARK: - Hero header

struct AircraftDetailHeroView: View {
    let aircraft: Aircraft
    var confidence: Double? = nil
    var remainingTime: String? = nil

    private var brand: AirlineBrand? { AirlineBranding.brand(for: aircraft) }
    private var accent: Color {
        if let confidence {
            return AirlineBranding.accentColor(for: aircraft, confidence: confidence)
        }
        return brand?.displayAccent ?? SpotProColors.textPrimary
    }

    var body: some View {
        HStack(alignment: .center, spacing: SpotProSpacing.md) {
            airlineMark
            VStack(alignment: .leading, spacing: SpotProSpacing.xs) {
                Text(SpotProFormatters.flightNumber(from: aircraft))
                    .font(SpotProTypography.flightNumber(26))
                    .foregroundStyle(accent)
                if let airline = SpotProFormatters.airlineLabel(from: aircraft) {
                    Text(airline)
                        .font(SpotProTypography.body())
                        .foregroundStyle(SpotProColors.textSecondary)
                }
                metaRow
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var airlineMark: some View {
        if let monogram = brand?.monogram {
            Text(monogram)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(accent)
                .frame(width: 48, height: 48)
                .background {
                    Circle()
                        .fill(accent.opacity(0.15))
                        .overlay(Circle().strokeBorder(accent.opacity(0.35), lineWidth: 1))
                }
        } else {
            Image(systemName: "airplane")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 48, height: 48)
                .background {
                    Circle()
                        .fill(SpotProColors.pillFill)
                        .overlay(Circle().strokeBorder(SpotProColors.border, lineWidth: 0.5))
                }
        }
    }

    @ViewBuilder
    private var metaRow: some View {
        HStack(spacing: SpotProSpacing.sm) {
            if let confidence {
                HStack(spacing: SpotProSpacing.xs) {
                    SpotProStatusDot(color: SpotProColors.confidenceAccent(confidence), size: 7)
                    Text("\(Int(confidence * 100))% match")
                        .font(SpotProTypography.caption())
                        .foregroundStyle(SpotProColors.confidenceAccent(confidence))
                }
            }
            if let remainingTime, remainingTime != "—" {
                if confidence != nil {
                    Text("·")
                        .foregroundStyle(SpotProColors.textTertiary)
                }
                Label(remainingTime, systemImage: "clock")
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textTertiary)
            }
        }
    }
}

// MARK: - Route strip

struct AircraftRouteStripView: View {
    let origin: String?
    let destination: String?
    var accent: Color = SpotProColors.textPrimary

    private var originCode: String {
        origin?.trimmingCharacters(in: .whitespaces).uppercased() ?? "—"
    }

    private var destinationCode: String {
        destination?.trimmingCharacters(in: .whitespaces).uppercased() ?? "—"
    }

    var body: some View {
        VStack(spacing: SpotProSpacing.sm) {
            HStack {
                airportColumn(code: originCode, label: "Origin")
                Spacer()
                Image(systemName: "airplane")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accent)
                    .rotationEffect(.degrees(90))
                Spacer()
                airportColumn(code: destinationCode, label: "Destination", alignment: .trailing)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(SpotProColors.borderSubtle)
                        .frame(height: 2)
                    Capsule()
                        .fill(accent.opacity(0.85))
                        .frame(width: geo.size.width * 0.42, height: 2)
                    Image(systemName: "airplane")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(SpotProColors.textPrimary)
                        .offset(x: geo.size.width * 0.42 - 6)
                }
            }
            .frame(height: 12)
        }
        .padding(SpotProSpacing.md)
        .background {
            RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous)
                .fill(SpotProColors.backgroundSecondary)
        }
        .overlay {
            RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous)
                .strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5)
        }
    }

    private func airportColumn(code: String, label: String, alignment: HorizontalAlignment = .leading) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(code)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(SpotProColors.textPrimary)
            Text(label)
                .font(SpotProTypography.caption())
                .foregroundStyle(SpotProColors.textTertiary)
        }
    }
}

// MARK: - Live metrics

struct AircraftLiveMetric: Identifiable {
    let id: String
    let icon: String
    let label: String
    let value: String
}

struct AircraftLiveMetricsGrid: View {
    let metrics: [AircraftLiveMetric]

    private let columns = [
        GridItem(.flexible(), spacing: SpotProSpacing.sm),
        GridItem(.flexible(), spacing: SpotProSpacing.sm),
        GridItem(.flexible(), spacing: SpotProSpacing.sm)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: SpotProSpacing.sm) {
            ForEach(metrics) { metric in
                VStack(spacing: SpotProSpacing.xs) {
                    Image(systemName: metric.icon)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(SpotProColors.textTertiary)
                    Text(metric.value)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(SpotProColors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(metric.label)
                        .font(SpotProTypography.caption())
                        .foregroundStyle(SpotProColors.textTertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, SpotProSpacing.md)
                .background {
                    RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous)
                        .fill(SpotProColors.backgroundSecondary)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous)
                        .strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5)
                }
            }
        }
    }
}

// MARK: - Grouped detail sections

struct AircraftDetailSectionView<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.sm) {
            Text(title.uppercased())
                .font(SpotProTypography.microCaps())
                .foregroundStyle(SpotProColors.textTertiary)
                .tracking(1.1)

            VStack(spacing: 0) {
                content
            }
            .clipShape(RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous)
                    .strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5)
            }
        }
    }
}

struct AircraftDetailRowView: View {
    let label: String
    let value: String
    var isLast: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textTertiary)
                Spacer(minLength: SpotProSpacing.md)
                Text(value)
                    .font(SpotProTypography.mono())
                    .foregroundStyle(SpotProColors.textPrimary)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.horizontal, SpotProSpacing.md)
            .padding(.vertical, SpotProSpacing.sm + 2)

            if !isLast {
                Divider()
                    .overlay(SpotProColors.borderSubtle)
                    .padding(.leading, SpotProSpacing.md)
            }
        }
        .background(SpotProColors.backgroundSecondary)
    }
}

struct AircraftDetailPairGrid: View {
    let pairs: [(label: String, value: String)]

    private let columns = [
        GridItem(.flexible(), spacing: 0),
        GridItem(.flexible(), spacing: 0)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 0) {
            ForEach(Array(pairs.enumerated()), id: \.offset) { index, pair in
                gridCell(label: pair.label, value: pair.value, index: index)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous)
                .strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5)
        }
    }

    private func gridCell(label: String, value: String, index: Int) -> some View {
        let isLeft = index % 2 == 0
        let isTopRow = index < 2

        return VStack(alignment: .leading, spacing: SpotProSpacing.xs) {
            Text(label)
                .font(SpotProTypography.caption())
                .foregroundStyle(SpotProColors.textTertiary)
            Text(value)
                .font(SpotProTypography.mono())
                .foregroundStyle(SpotProColors.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SpotProSpacing.md)
        .background(SpotProColors.backgroundSecondary)
        .overlay(alignment: .trailing) {
            if isLeft {
                Rectangle()
                    .fill(SpotProColors.borderSubtle)
                    .frame(width: 0.5)
            }
        }
        .overlay(alignment: .bottom) {
            if isTopRow && pairs.count > 2 {
                Rectangle()
                    .fill(SpotProColors.borderSubtle)
                    .frame(height: 0.5)
            }
        }
    }
}

// MARK: - Shared detail content (camera + map)

struct AircraftDetailContext: Equatable {
    let aircraft: Aircraft
    var confidence: Double?
    var distanceMeters: Double?
    var relativeBearingDegrees: Double?
    var elevationAngleDegrees: Double?
    var remainingFlightTime: String?
    var trail: [AircraftTrailPoint] = []

    static func from(tracked: TrackedAircraft) -> AircraftDetailContext {
        AircraftDetailContext(
            aircraft: tracked.aircraft,
            confidence: tracked.confidence,
            distanceMeters: tracked.distanceMeters,
            relativeBearingDegrees: tracked.relativeBearingDegrees,
            elevationAngleDegrees: tracked.elevationAngleDegrees,
            remainingFlightTime: tracked.remainingFlightTime,
            trail: []
        )
    }

    static func fromMap(
        aircraft: Aircraft,
        userCoordinate: CLLocationCoordinate2D?,
        userAltitudeMeters: Double?,
        trail: [AircraftTrailPoint]
    ) -> AircraftDetailContext {
        let estimator = FlightTimeEstimator()
        var distance: Double?
        var bearing: Double?
        var elevation: Double?

        if let userCoordinate {
            distance = GeoMath.haversineDistanceMeters(from: userCoordinate, to: aircraft.coordinate)
            bearing = GeoMath.initialBearingDegrees(from: userCoordinate, to: aircraft.coordinate)
            if let dist = distance, dist > 0 {
                let userPose = UserPose(
                    latitude: userCoordinate.latitude,
                    longitude: userCoordinate.longitude,
                    altitudeMeters: userAltitudeMeters ?? 0,
                    ellipsoidalAltitudeMeters: userAltitudeMeters,
                    headingDegrees: 0,
                    pitchDegrees: 0,
                    rollDegrees: 0,
                    yawDegrees: 0,
                    gravity: .skyFacingPortrait,
                    attitude: .identity,
                    cameraFrame: .skyFacingPortrait,
                    lookBearingDegrees: 0,
                    lookElevationDegrees: 0,
                    timestamp: .distantPast
                )
                elevation = AltitudeProjection.horizonElevationDegrees(user: userPose, aircraft: aircraft)
            }
        }

        return AircraftDetailContext(
            aircraft: aircraft,
            confidence: nil,
            distanceMeters: distance,
            relativeBearingDegrees: bearing,
            elevationAngleDegrees: elevation,
            remainingFlightTime: estimator.estimateRemainingTime(for: aircraft),
            trail: trail
        )
    }
}

struct AircraftDetailContentView: View {
    let context: AircraftDetailContext

    private var aircraft: Aircraft { context.aircraft }
    private var accent: Color {
        if let confidence = context.confidence {
            return AirlineBranding.accentColor(for: aircraft, confidence: confidence)
        }
        return AirlineBranding.accentColor(for: aircraft, confidence: 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.xl) {
            AircraftDetailHeroView(
                aircraft: aircraft,
                confidence: context.confidence,
                remainingTime: context.remainingFlightTime
            )

            if SpotProFormatters.hasRoute(origin: aircraft.origin, destination: aircraft.destination) {
                FlightRouteProgressView(
                    origin: aircraft.origin,
                    destination: aircraft.destination,
                    progress: FlightActivitySnapshot.routeProgress(for: aircraft),
                    accent: accent
                )
            }

            AircraftLiveMetricsGrid(metrics: liveMetrics)

            AircraftDetailSectionView(title: "Flight status") {
                flightStatusRows
            }

            AircraftDetailSectionView(title: "Aircraft information") {
                AircraftDetailPairGrid(pairs: aircraftInfoPairs)
            }

            if hasSpottingData {
                AircraftDetailSectionView(title: spottingSectionTitle) {
                    spottingRows
                }
            }

            if !context.trail.isEmpty {
                trailSection
            } else if context.confidence == nil {
                Text("Flight path builds as we track this aircraft on the map.")
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textTertiary)
                    .padding(.horizontal, SpotProSpacing.xs)
            }
        }
    }

    private var spottingSectionTitle: String {
        context.confidence != nil ? "Spotting" : "From your location"
    }

    private var hasSpottingData: Bool {
        context.relativeBearingDegrees != nil
            || context.elevationAngleDegrees != nil
            || context.confidence != nil
    }

    private var liveMetrics: [AircraftLiveMetric] {
        var items: [AircraftLiveMetric] = [
            AircraftLiveMetric(
                id: "altitude",
                icon: "arrow.up.and.down",
                label: "Altitude",
                value: SpotProFormatters.altitude(aircraft.barometricAltitudeMeters)
            ),
            AircraftLiveMetric(
                id: "speed",
                icon: "speedometer",
                label: "Speed",
                value: SpotProFormatters.speedKmh(aircraft.groundSpeedMetersPerSecond)
            )
        ]
        if let distance = context.distanceMeters {
            items.append(AircraftLiveMetric(
                id: "distance",
                icon: "location",
                label: "Distance",
                value: SpotProFormatters.distance(distance)
            ))
        }
        return items
    }

    @ViewBuilder
    private var flightStatusRows: some View {
        AircraftDetailRowView(label: "Heading", value: formatHeading(aircraft.trueTrackDegrees))
        AircraftDetailRowView(label: "Vertical speed", value: formatVerticalRate(aircraft.verticalRateMetersPerSecond))
        if let remaining = context.remainingFlightTime, remaining != "—" {
            AircraftDetailRowView(
                label: "Ground speed",
                value: SpotProFormatters.speedKnots(aircraft.groundSpeedMetersPerSecond)
            )
            AircraftDetailRowView(label: "Est. remaining", value: remaining, isLast: true)
        } else {
            AircraftDetailRowView(
                label: "Ground speed",
                value: SpotProFormatters.speedKnots(aircraft.groundSpeedMetersPerSecond),
                isLast: true
            )
        }
    }

    private var aircraftInfoPairs: [(label: String, value: String)] {
        [
            ("Type", aircraft.aircraftType?.uppercased() ?? "—"),
            ("Registration", aircraft.registration?.uppercased() ?? "—"),
            ("ICAO24", aircraft.icao24.uppercased()),
            ("Airline", SpotProFormatters.airlineLabel(from: aircraft) ?? "—")
        ]
    }

    @ViewBuilder
    private var spottingRows: some View {
        let rows = spottingRowData
        ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
            AircraftDetailRowView(label: row.label, value: row.value, isLast: index == rows.count - 1)
        }
    }

    private var spottingRowData: [(label: String, value: String)] {
        var rows: [(String, String)] = []
        if let bearing = context.relativeBearingDegrees {
            rows.append((
                context.confidence != nil ? "Bearing from you" : "Bearing",
                String(format: context.confidence != nil ? "%+.0f°" : "%.0f°", bearing)
            ))
        }
        if let elevation = context.elevationAngleDegrees {
            rows.append(("Elevation angle", String(format: "%.0f°", elevation)))
        }
        if let confidence = context.confidence {
            rows.append(("Match confidence", "\(Int(confidence * 100))%"))
        } else if !rows.isEmpty {
            rows.append((
                "Last updated",
                context.aircraft.lastUpdated.formatted(date: .omitted, time: .shortened)
            ))
        }
        return rows
    }

    private var trailSection: some View {
        let recent = Array(context.trail.suffix(5).reversed())
        return AircraftDetailSectionView(title: "Flight path") {
            VStack(alignment: .leading, spacing: 0) {
                Text(trailSummary)
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textSecondary)
                    .padding(.horizontal, SpotProSpacing.md)
                    .padding(.vertical, SpotProSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(SpotProColors.backgroundSecondary)

                Divider().overlay(SpotProColors.borderSubtle)

                ForEach(Array(recent.enumerated()), id: \.element.id) { index, point in
                    AircraftDetailRowView(
                        label: point.timestamp.formatted(date: .omitted, time: .shortened),
                        value: trailPointValue(point),
                        isLast: index == recent.count - 1
                    )
                }
            }
        }
    }

    private func trailPointValue(_ point: AircraftTrailPoint) -> String {
        var parts: [String] = [
            String(format: "%.3f°, %.3f°", point.coordinate.latitude, point.coordinate.longitude)
        ]
        if let alt = point.altitudeMeters {
            parts.append(SpotProFormatters.altitude(alt))
        }
        return parts.joined(separator: " · ")
    }

    private var trailSummary: String {
        let trail = context.trail
        guard let first = trail.first, let last = trail.last else { return "" }
        let distance = trailPathDistanceMeters()
        let duration = last.timestamp.timeIntervalSince(first.timestamp)
        let minutes = max(1, Int(duration / 60))
        return "\(trail.count) points · \(SpotProFormatters.distance(distance)) tracked · \(minutes)m"
    }

    private func trailPathDistanceMeters() -> Double {
        guard context.trail.count >= 2 else { return 0 }
        var total = 0.0
        for index in 1..<context.trail.count {
            total += GeoMath.haversineDistanceMeters(
                from: context.trail[index - 1].coordinate,
                to: context.trail[index].coordinate
            )
        }
        return total
    }

    private func formatHeading(_ degrees: Double?) -> String {
        guard let degrees else { return "—" }
        return String(format: "%.0f°", AngleMath.normalize360(degrees))
    }

    private func formatVerticalRate(_ metersPerSecond: Double?) -> String {
        guard let mps = metersPerSecond else { return "—" }
        let fpm = mps * 196.85
        let sign = fpm >= 0 ? "+" : ""
        return String(format: "%@%.0f fpm", sign, fpm)
    }
}
