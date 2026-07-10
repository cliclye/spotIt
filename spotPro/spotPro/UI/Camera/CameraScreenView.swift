import SwiftUI

enum OverlayDisplayMode: String, CaseIterable {
    case compact
    case full

    var label: String {
        switch self {
        case .compact: return "Compact"
        case .full: return "Full"
        }
    }

    var icon: String {
        switch self {
        case .compact: return "rectangle.compress.vertical"
        case .full: return "rectangle.expand.vertical"
        }
    }
}

struct CameraScreenView: View {
    @ObservedObject var cameraService: CameraService
    let tracked: [TrackedAircraft]
    var airportMarkers: [AirportMarker] = []
    var airborneCount: Int = 0
    var visibleCount: Int = 0
    var skyBlend: Double = 0
    var debugState: PipelineDebugState = .empty
    var adsbWarning: String? = nil
    var adsbLastPoll: Date? = nil
    @Binding var showDebug: Bool
    @Binding var overlayMode: OverlayDisplayMode
    var onSelectAircraft: ((TrackedAircraft) -> Void)? = nil
    @State private var debugExpanded = false

    var body: some View {
        ZStack {
            cameraLayer
            CameraHUDView(
                skyBlend: skyBlend,
                leaderScreenPoint: tracked.first(where: \.isLeader)?.screenPoint,
                leaderAccent: leaderAccentColor,
                resolution: cameraService.intrinsics.resolution
            )
            if overlayMode == .full {
                subtleVignette
            }
            AirportOverlayView(
                markers: airportMarkers,
                resolution: cameraService.intrinsics.resolution,
                overlayOpacity: skyBlend
            )
            AircraftOverlayView(
                tracked: tracked,
                resolution: cameraService.intrinsics.resolution,
                overlayMode: overlayMode,
                showDebugLabels: showDebug,
                overlayOpacity: skyBlend,
                onSelect: onSelectAircraft
            )
            topChrome
            bottomChrome
            if showDebug {
                DebugOverlayView(state: debugState, isExpanded: $debugExpanded)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if cameraService.permissionDenied {
                permissionDeniedOverlay
            }
        }
        .ignoresSafeArea()
        .background(Color.black)
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.22), value: skyBlend)
        .animation(.easeInOut(duration: 0.25), value: showDebug)
        .animation(.easeInOut(duration: 0.2), value: overlayMode)
        .animation(.easeInOut(duration: 0.2), value: tracked.count)
    }

    private var leaderAccentColor: Color {
        guard let leader = tracked.first(where: \.isLeader) else { return .white }
        return AirlineBranding.accentColor(for: leader.aircraft, confidence: leader.confidence)
    }

    private var trafficCountLabel: String {
        let radius = Int(AppConfiguration.cameraAdsbRadiusKm)
        if visibleCount > 0, visibleCount < airborneCount {
            return "\(visibleCount) visible · \(airborneCount) in \(radius) km"
        }
        if airborneCount > 0 {
            return "\(airborneCount) airborne · \(radius) km"
        }
        if adsbLastPoll != nil {
            return "No traffic in \(radius) km"
        }
        return "Scanning \(radius) km…"
    }

    @ViewBuilder
    private var topChrome: some View {
        if skyBlend > 0.35 {
            VStack {
                HStack(spacing: SpotProSpacing.sm) {
                    SpotProStatusDot(
                        color: airborneCount > 0 ? SpotProColors.neonGreen : SpotProColors.textTertiary,
                        size: 7
                    )
                    Image(systemName: airborneCount > 0 ? "airplane" : "antenna.radiowaves.left.and.right")
                        .font(.system(size: 11, weight: .medium))
                    Text(trafficCountLabel)
                        .font(SpotProTypography.caption())
                }
                .foregroundStyle(SpotProColors.textPrimary)
                .padding(.horizontal, SpotProSpacing.md)
                .padding(.vertical, SpotProSpacing.sm)
                .background {
                    Capsule()
                        .fill(SpotProColors.backgroundCard.opacity(0.92))
                        .overlay(Capsule().strokeBorder(SpotProColors.neonGreen.opacity(airborneCount > 0 ? 0.35 : 0.12), lineWidth: 0.5))
                }
                .shadow(color: SpotProColors.neonGreen.opacity(airborneCount > 0 ? 0.2 : 0), radius: 12, y: 4)
                .padding(.top, SpotProSpacing.sm)
                .opacity(skyBlend)

                Spacer()
            }
            .safeAreaPadding(.top, 52)
            .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var bottomChrome: some View {
        VStack {
            Spacer()

            if let adsbWarning, skyBlend > 0.2 {
                statusBanner(adsbWarning, icon: "exclamationmark.triangle")
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if skyBlend < 0.4 {
                skyHintCard
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else if skyBlend > 0.5, airborneCount == 0, adsbLastPoll != nil, adsbWarning == nil {
                statusBanner("No aircraft in view — pan slowly across the sky", icon: "binoculars")
                    .transition(.opacity)
            }
        }
        .safeAreaPadding(.bottom, 88)
        .allowsHitTesting(false)
    }

    private var skyHintCard: some View {
        VStack(spacing: SpotProSpacing.sm) {
            ZStack {
                Circle()
                    .fill(SpotProColors.neonGreen.opacity(0.1))
                    .frame(width: 56, height: 56)
                Image(systemName: "arrow.up.circle")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(SpotProColors.neonGreen)
            }
            Text("Hold phone vertically or tilt back")
                .font(SpotProTypography.headline())
                .foregroundStyle(SpotProColors.textPrimary)
            Text("Hold your phone like a VR headset and move smoothly to scan the sky.")
                .font(SpotProTypography.caption())
                .foregroundStyle(SpotProColors.textTertiary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, SpotProSpacing.xl)
        .padding(.vertical, SpotProSpacing.lg)
        .spotProGlassCard(accent: SpotProColors.neonGreen.opacity(0.15), padding: SpotProSpacing.lg)
        .padding(.horizontal, SpotProSpacing.lg)
        .opacity(1 - skyBlend)
    }

    private func statusBanner(_ message: String, icon: String) -> some View {
        HStack(spacing: SpotProSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(SpotProColors.neonGreen)
            Text(message)
                .font(SpotProTypography.caption())
                .multilineTextAlignment(.leading)
        }
        .foregroundStyle(SpotProColors.textSecondary)
        .padding(.horizontal, SpotProSpacing.md)
        .padding(.vertical, SpotProSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous)
                .fill(SpotProColors.backgroundCard.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: SpotProRadius.badge, style: .continuous)
                        .strokeBorder(SpotProColors.neonGreen.opacity(0.25), lineWidth: 0.5)
                )
        }
        .padding(.horizontal, SpotProSpacing.lg)
    }

    @ViewBuilder
    private var cameraLayer: some View {
        Group {
            if cameraService.isRunning || !cameraService.permissionDenied {
                CameraView(session: cameraService.session, captureDevice: cameraService.captureDevice)
            } else {
                SpotProColors.backgroundSecondary
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var subtleVignette: some View {
        LinearGradient(
            colors: [
                Color.black.opacity(0.14),
                Color.clear,
                Color.black.opacity(0.1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .allowsHitTesting(false)
        .opacity(skyBlend)
    }

    private var permissionDeniedOverlay: some View {
        VStack(spacing: SpotProSpacing.lg) {
            Image(systemName: "camera.fill")
                .font(.system(size: 36))
                .foregroundStyle(SpotProColors.textTertiary)
            Text("Camera Access Required")
                .font(SpotProTypography.headline())
                .foregroundStyle(SpotProColors.textPrimary)
            Text("Enable camera permission in Settings to identify aircraft.")
                .font(SpotProTypography.body())
                .foregroundStyle(SpotProColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, SpotProSpacing.xxl)
        }
        .spotProPanel(padding: SpotProSpacing.lg)
        .padding(SpotProSpacing.xxl)
    }
}

#Preview {
    CameraScreenView(
        cameraService: CameraService(),
        tracked: [],
        showDebug: .constant(false),
        overlayMode: .constant(.compact)
    )
}
