import CoreLocation
import SwiftUI

@main
struct SpotProApp: App {
    var body: some Scene {
        WindowGroup {
            SpotProRootView()
        }
    }
}

struct SpotProRootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @StateObject private var locationService = LocationService()
    @StateObject private var motionService = MotionService()
    @StateObject private var cameraService = CameraService()
    @StateObject private var pipeline = IdentificationPipeline()
    @StateObject private var trackedFlightManager = TrackedFlightManager()

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                NavigationStack {
                    HomeView()
                }
            } else {
                OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
            }
        }
        .environmentObject(locationService)
        .environmentObject(motionService)
        .environmentObject(cameraService)
        .environmentObject(pipeline)
        .environmentObject(trackedFlightManager)
    }
}

/// Camera screen wrapper — starts services on appear, tears down on disappear.
struct CameraDestinationView: View {
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var motionService: MotionService
    @EnvironmentObject private var cameraService: CameraService
    @EnvironmentObject private var pipeline: IdentificationPipeline
    @EnvironmentObject private var trackedFlightManager: TrackedFlightManager
    @Environment(\.dismiss) private var dismiss

    @State private var showDebug = false
    @State private var overlayMode: OverlayDisplayMode = .compact
    @State private var permissionMessage: String?
    @State private var selectedAircraft: TrackedAircraft?

    var body: some View {
        ZStack {
            CameraScreenView(
                cameraService: cameraService,
                tracked: pipeline.trackedAircraft,
                airportMarkers: pipeline.skyBlend > 0.15 ? pipeline.visibleAirports : [],
                airborneCount: pipeline.debugState.nearbyAircraftCount,
                visibleCount: pipeline.debugState.fovFilteredCount,
                skyBlend: pipeline.skyBlend,
                debugState: pipeline.debugState,
                adsbWarning: pipeline.adsbWarning,
                adsbLastPoll: pipeline.adsbLastPoll,
                showDebug: $showDebug,
                overlayMode: $overlayMode,
                onSelectAircraft: { selectedAircraft = $0 }
            )

            if AppConfiguration.useSimulatorMocks {
                VStack {
                    HStack {
                        Spacer()
                        Text("Simulator Mode")
                            .font(SpotProTypography.microCaps())
                            .foregroundStyle(SpotProColors.textPrimary)
                            .padding(.horizontal, SpotProSpacing.sm)
                            .padding(.vertical, SpotProSpacing.xs)
                            .spotProPill(foreground: SpotProColors.textPrimary)
                            .padding()
                    }
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            if let permissionMessage {
                VStack {
                    Spacer()
                    Text(permissionMessage)
                        .font(SpotProTypography.caption())
                        .foregroundStyle(SpotProColors.textSecondary)
                        .padding(SpotProSpacing.sm)
                        .spotProPanel(padding: SpotProSpacing.sm)
                        .padding(.bottom, 40)
                }
                .allowsHitTesting(false)
            }

            VStack {
                HStack(alignment: .center) {
                    SpotProBackButton(action: { dismiss() })
                    Spacer()
                    HStack(spacing: SpotProSpacing.sm) {
                        Button {
                            overlayMode = overlayMode == .compact ? .full : .compact
                        } label: {
                            Image(systemName: overlayMode.icon)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(SpotProColors.textPrimary)
                                .frame(width: 36, height: 36)
                                .background {
                                    Circle()
                                        .fill(Color.black.opacity(0.45))
                                        .overlay(Circle().strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5))
                                }
                        }
                        .accessibilityLabel("Toggle overlay mode")

                        Button {
                            showDebug.toggle()
                        } label: {
                            Image(systemName: showDebug ? "ladybug.fill" : "ladybug")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(showDebug ? SpotProColors.textPrimary : SpotProColors.textTertiary)
                                .frame(width: 36, height: 36)
                                .background {
                                    Circle()
                                        .fill(Color.black.opacity(0.45))
                                        .overlay(Circle().strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5))
                                }
                        }
                        .accessibilityLabel("Toggle debug overlay")
                    }
                }
                .padding(.horizontal, SpotProSpacing.lg)
                .padding(.top, SpotProSpacing.xs)
                Spacer()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let pinned = trackedFlightManager.pinnedAircraft {
                LiveTrackingPill(
                    aircraft: pinned,
                    onStop: { Task { await trackedFlightManager.stopTracking() } }
                )
                .padding(.horizontal, SpotProSpacing.lg)
                .padding(.bottom, SpotProSpacing.sm)
            }
        }
        .sheet(item: $selectedAircraft) { aircraft in
            AircraftDetailSheet(tracked: aircraft)
                .environmentObject(trackedFlightManager)
                .presentationDetents([.medium, .large])
        }
        .task {
            await setup()
        }
        .onDisappear {
            teardown()
        }
        .onChange(of: pipeline.trackedAircraft.map(\.aircraft.id)) { _, _ in
            Task {
                await trackedFlightManager.updateIfPinned(from: pipeline.trackedAircraft.map(\.aircraft))
            }
        }
        .onChange(of: pipeline.nearbyAircraft.map(\.id)) { _, _ in
            Task { await trackedFlightManager.updateIfPinned(from: pipeline.nearbyAircraft) }
        }
    }

    private func setup() async {
        pipeline.configure(
            locationService: locationService,
            motionService: motionService,
            cameraService: cameraService
        )

        if AppConfiguration.useSimulatorMocks {
            motionService.start()
            pipeline.start()
            return
        }

        locationService.requestPermission()
        locationService.start()
        motionService.start()
        pipeline.start()

        if locationService.authorizationStatus == .denied {
            permissionMessage = "Location access improves identification accuracy."
        }

        await cameraService.requestPermissionAndConfigure()
        if !cameraService.permissionDenied {
            cameraService.start()
        }
    }

    private func teardown() {
        pipeline.stop()
        cameraService.stop()
        motionService.stop()
    }
}

/// Map tracker — worldwide ADS-B traffic (camera spotting stays within 100 km).
struct MapDestinationView: View {
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var motionService: MotionService
    @EnvironmentObject private var cameraService: CameraService
    @EnvironmentObject private var pipeline: IdentificationPipeline
    @EnvironmentObject private var trackedFlightManager: TrackedFlightManager
    @Environment(\.dismiss) private var dismiss

    @State private var selectedAircraft: Aircraft?

    private var mapUserCoordinate: CLLocationCoordinate2D? {
        if let coordinate = locationService.bestCoordinate,
           coordinate.latitude != 0 || coordinate.longitude != 0 {
            return coordinate
        }
        if AppConfiguration.useSimulatorMocks {
            return UserPose.simulatedSFOApproach().coordinate
        }
        return locationService.bestCoordinate
    }

    var body: some View {
        MapTrackerView(
            aircraft: pipeline.nearbyAircraft,
            userCoordinate: mapUserCoordinate,
            selectedAircraft: selectedAircraft,
            selectedTrail: selectedAircraft.map { pipeline.trail(for: $0) } ?? [],
            providerName: pipeline.providerName,
            scopeLabel: pipeline.mapScopeLabel,
            lastUpdated: pipeline.adsbLastPoll,
            statusMessage: pipeline.adsbWarning,
            isLoadingAircraft: pipeline.isLoadingADSB,
            onSelect: { selectedAircraft = $0 },
            onViewportChange: { region in
                pipeline.updateMapViewport(MapViewportQuery(region: region))
            }
        )
        .background(SpotProColors.backgroundPrimary)
        .preferredColorScheme(.dark)
        .sheet(item: $selectedAircraft, onDismiss: { selectedAircraft = nil }) { aircraft in
            AircraftDetailSheet(
                context: AircraftDetailContext.fromMap(
                    aircraft: aircraft,
                    userCoordinate: mapUserCoordinate,
                    userAltitudeMeters: locationService.latestLocation?.altitude,
                    trail: pipeline.trail(for: aircraft)
                )
            )
            .environmentObject(trackedFlightManager)
            .presentationDetents([.medium, .large])
        }
        .navigationBarBackButtonHidden(true)
        .toolbarBackground(SpotProColors.backgroundPrimary.opacity(0.92), for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                SpotProBackButton(action: { dismiss() })
            }
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("Live Map")
                        .font(SpotProTypography.headline())
                        .foregroundStyle(SpotProColors.textPrimary)
                    if let pinned = trackedFlightManager.pinnedAircraft {
                        Text("Tracking \(SpotProFormatters.flightNumber(from: pinned))")
                            .font(SpotProTypography.caption())
                            .foregroundStyle(SpotProColors.neonGreen)
                    }
                }
            }
        }
        .task {
            await setup()
        }
        .onDisappear {
            teardown()
        }
        .onChange(of: pipeline.nearbyAircraft.map(\.id)) { _, _ in
            guard let selected = selectedAircraft,
                  let updated = pipeline.nearbyAircraft.first(where: { $0.id == selected.id }) else {
                return
            }
            selectedAircraft = updated
        }
        .onChange(of: pipeline.adsbLastPoll) { _, _ in
            guard let selected = selectedAircraft,
                  let updated = pipeline.nearbyAircraft.first(where: { $0.id == selected.id }) else {
                return
            }
            selectedAircraft = updated
        }
        .onChange(of: pipeline.nearbyAircraft.map(\.id)) { _, _ in
            Task { await trackedFlightManager.updateIfPinned(from: pipeline.nearbyAircraft) }
        }
    }

    private func setup() async {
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

    private func teardown() {
        pipeline.stopMapOnly()
    }
}
