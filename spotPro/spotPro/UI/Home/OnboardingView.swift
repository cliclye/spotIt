import SwiftUI

struct OnboardingView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var page = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "camera.viewfinder",
            accent: SpotProColors.neonGreen,
            title: "Sky Spot",
            detail: "Point your phone at the sky. We fuse live ADS-B data with camera and motion sensors to identify aircraft in view."
        ),
        OnboardingPage(
            icon: "map.fill",
            accent: SpotProColors.accentOrange,
            title: "Live Map",
            detail: "Explore worldwide traffic with neon flight paths, trails, and rich flight cards — pan anywhere on the globe."
        ),
        OnboardingPage(
            icon: "dot.radiowaves.left.and.right",
            accent: SpotProColors.neonGreen,
            title: "Dynamic Island",
            detail: "Pin any flight to track it from your lock screen and Dynamic Island with live speed, altitude, and route progress."
        ),
        OnboardingPage(
            icon: "arrow.up.circle",
            accent: SpotProColors.accentOrange,
            title: "Spotting tips",
            detail: "Hold your phone vertically with the back camera facing up. Avoid bright sun in the lens. Works best near airports and flight paths."
        ),
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    SpotProColors.backgroundPrimary,
                    SpotProColors.backgroundSecondary.opacity(0.6),
                    SpotProColors.backgroundPrimary
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: SpotProSpacing.xl) {
                header
                    .padding(.top, SpotProSpacing.xxl)

                TabView(selection: $page) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                        pageContent(item)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .frame(height: 380)

                Button(action: advance) {
                    Text(page < pages.count - 1 ? "Continue" : "Get Started")
                }
                .buttonStyle(SpotProPrimaryButtonStyle())
                .padding(.horizontal, SpotProSpacing.xl)

                if page < pages.count - 1 {
                    Button("Skip") {
                        hasCompletedOnboarding = true
                    }
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textTertiary)
                }

                Spacer()
                    .frame(height: SpotProSpacing.xl)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        SpotProBrandMark(
            style: .hero,
            iconSize: 72,
            titleSize: 32,
            subtitle: "Aircraft identification · reimagined"
        )
    }

    private func pageContent(_ item: OnboardingPage) -> some View {
        VStack(spacing: SpotProSpacing.lg) {
            ZStack {
                Circle()
                    .fill(item.accent.opacity(0.12))
                    .frame(width: 100, height: 100)
                Circle()
                    .strokeBorder(item.accent.opacity(0.35), lineWidth: 1)
                    .frame(width: 100, height: 100)
                Image(systemName: item.icon)
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(item.accent)
            }

            Text(item.title)
                .font(SpotProTypography.headline())
                .fontWeight(.bold)
                .foregroundStyle(SpotProColors.textPrimary)
                .multilineTextAlignment(.center)

            Text(item.detail)
                .font(SpotProTypography.body())
                .foregroundStyle(SpotProColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, SpotProSpacing.xl)
        }
    }

    private func advance() {
        if page < pages.count - 1 {
            withAnimation { page += 1 }
        } else {
            hasCompletedOnboarding = true
        }
    }
}

private struct OnboardingPage {
    let icon: String
    let accent: Color
    let title: String
    let detail: String
}

#Preview {
    OnboardingView(hasCompletedOnboarding: .constant(false))
}
