import AVFoundation
import CoreLocation
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var motionService: MotionService
    @EnvironmentObject private var cameraService: CameraService
    @EnvironmentObject private var pipeline: IdentificationPipeline
    @EnvironmentObject private var trackedFlightManager: TrackedFlightManager
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showOnboarding = false

    var body: some View {
        ScrollView {
            VStack(spacing: SpotProSpacing.xl) {
                headerSection
                    .padding(.top, SpotProSpacing.lg)

                if let pinned = trackedFlightManager.pinnedAircraft {
                    LiveTrackingBanner(
                        aircraft: pinned,
                        statusMessage: trackedFlightManager.statusMessage,
                        accent: AirlineBranding.accentColor(for: pinned, confidence: 1),
                        onStop: { Task { await trackedFlightManager.stopTracking() } }
                    )
                }

                quickActionsSection

                if !pipeline.nearbyAircraft.isEmpty {
                    liveTrafficSection
                }

                if !trackedFlightManager.recentHistory.isEmpty {
                    recentSection
                }

                permissionsCompact
            }
            .padding(.horizontal, SpotProSpacing.lg)
            .padding(.bottom, SpotProSpacing.xxl)
        }
        .background(
            LinearGradient(
                colors: [
                    SpotProColors.backgroundPrimary,
                    SpotProColors.backgroundPrimary,
                    SpotProColors.backgroundSecondary.opacity(0.4)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
        .preferredColorScheme(.dark)
        .overlay(alignment: .topTrailing) {
            Button { showOnboarding = true } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 20))
                    .foregroundStyle(SpotProColors.textSecondary)
                    .padding(SpotProSpacing.lg)
            }
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
        }
        .onAppear(perform: startHomePreview)
        .onChange(of: pipeline.nearbyAircraft.map(\.id)) { _, _ in
            Task { await trackedFlightManager.updateIfPinned(from: pipeline.nearbyAircraft) }
        }
    }

    private func startHomePreview() {
        guard !pipeline.isCameraModeActive else { return }
        pipeline.configure(
            locationService: locationService,
            motionService: motionService,
            cameraService: cameraService
        )
        if AppConfiguration.useSimulatorMocks {
            pipeline.startMapOnly()
            return
        }
        locationService.requestPermission()
        locationService.start()
        pipeline.startMapOnly()
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.sm) {
            HStack(spacing: SpotProSpacing.sm) {
                if pipeline.isLoadingADSB && pipeline.nearbyAircraft.isEmpty {
                    ProgressView()
                        .controlSize(.small)
                        .tint(SpotProColors.neonGreen)
                } else {
                    SpotProStatusDot(
                        color: pipeline.nearbyAircraft.isEmpty ? SpotProColors.textTertiary : SpotProColors.neonGreen,
                        size: 8
                    )
                }
                Text(statusLabel)
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textSecondary)
            }

            SpotProBrandMark(
                style: .wordmark,
                iconSize: 44,
                titleSize: 38,
                subtitle: "Point · Identify · Track"
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var statusLabel: String {
        if pipeline.isLoadingADSB && pipeline.nearbyAircraft.isEmpty {
            return "Loading flights…"
        }
        if pipeline.nearbyAircraft.isEmpty {
            return "Scanning airspace"
        }
        return "\(pipeline.nearbyAircraft.count) flights live"
    }

    private var quickActionsSection: some View {
        VStack(spacing: SpotProSpacing.md) {
            NavigationLink {
                CameraDestinationView()
            } label: {
                FlightDeckActionTile(
                    title: "Sky Spot",
                    subtitle: "AR camera — identify aircraft in view",
                    icon: "camera.viewfinder",
                    accent: SpotProColors.neonGreen
                )
            }
            .buttonStyle(.plain)

            NavigationLink {
                MapDestinationView()
            } label: {
                FlightDeckActionTile(
                    title: "Live Map",
                    subtitle: "Worldwide traffic · trails · flight details",
                    icon: "map.fill",
                    accent: SpotProColors.accentOrange
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var liveTrafficSection: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.md) {
            sectionLabel("Nearby traffic", icon: "dot.radiowaves.left.and.right")

            ForEach(Array(pipeline.nearbyAircraft.prefix(5))) { aircraft in
                FlightDeckFlightCard(
                    aircraft: aircraft,
                    distanceMeters: distance(to: aircraft),
                    accent: AirlineBranding.accentColor(for: aircraft, confidence: 1)
                ) {
                    Task { await trackedFlightManager.startTracking(aircraft) }
                }
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.md) {
            sectionLabel("Recently tracked", icon: "clock.arrow.circlepath")

            ForEach(trackedFlightManager.recentHistory.prefix(4)) { aircraft in
                FlightDeckFlightCard(
                    aircraft: aircraft,
                    accent: AirlineBranding.accentColor(for: aircraft, confidence: 1)
                ) {
                    Task { await trackedFlightManager.startTracking(aircraft) }
                }
            }
        }
    }

    private var permissionsCompact: some View {
        VStack(alignment: .leading, spacing: SpotProSpacing.sm) {
            sectionLabel("Permissions", icon: "checkmark.shield")
            HStack(spacing: SpotProSpacing.lg) {
                permissionChip("Camera", ok: cameraPermissionStatus == .granted)
                permissionChip("Location", ok: locationPermissionStatus == .granted)
                permissionChip("Motion", ok: true)
            }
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

    private func sectionLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: SpotProSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(SpotProColors.neonGreen)
            Text(title)
                .font(SpotProTypography.headline())
                .foregroundStyle(SpotProColors.textPrimary)
        }
    }

    private func permissionChip(_ title: String, ok: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: ok ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 11))
                .foregroundStyle(ok ? SpotProColors.neonGreen : SpotProColors.textTertiary)
            Text(title)
                .font(SpotProTypography.caption())
                .foregroundStyle(SpotProColors.textSecondary)
        }
    }

    private func distance(to aircraft: Aircraft) -> Double? {
        guard let user = locationService.latestLocation?.coordinate else { return nil }
        return GeoMath.haversineDistanceMeters(from: user, to: aircraft.coordinate)
    }

    private var cameraPermissionStatus: PermissionStatus {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return .granted
        case .denied, .restricted: return .denied
        default: return .notDetermined
        }
    }

    private var locationPermissionStatus: PermissionStatus {
        switch locationService.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: return .granted
        case .denied, .restricted: return .denied
        default: return .notDetermined
        }
    }
}

private enum PermissionStatus {
    case granted, denied, notDetermined
}

#Preview {
    NavigationStack {
        HomeView()
            .environmentObject(LocationService())
            .environmentObject(MotionService())
            .environmentObject(CameraService())
            .environmentObject(IdentificationPipeline())
            .environmentObject(TrackedFlightManager())
    }
}
