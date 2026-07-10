import SwiftUI

/// Flat monochrome panel — no material blur (avoids double-glass with navigation bars).
struct SpotProPanel: ViewModifier {
    var cornerRadius: CGFloat = SpotProRadius.card
    var padding: CGFloat = SpotProSpacing.lg

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(SpotProColors.backgroundElevated)
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(SpotProColors.border, lineWidth: 0.5)
            }
    }
}

/// Card surface — flat monochrome by default; airline accent glow when accent is set.
struct SpotProGlassCard: ViewModifier {
    var cornerRadius: CGFloat = SpotProRadius.card
    var accentColor: Color? = nil
    var borderAccent: Color? = nil
    var padding: CGFloat = SpotProSpacing.lg

    private var hasAccent: Bool { accentColor != nil || borderAccent != nil }

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(hasAccent ? SpotProColors.glassFill : SpotProColors.backgroundElevated)
                    if let accentColor {
                        VStack {
                            Spacer()
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            accentColor.opacity(0),
                                            accentColor.opacity(0.4)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(height: 56)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        (borderAccent ?? accentColor ?? SpotProColors.border).opacity(
                            hasAccent ? 0.5 : 1
                        ),
                        lineWidth: borderAccent != nil ? 1 : 0.5
                    )
            }
            .shadow(color: (accentColor ?? borderAccent ?? .clear).opacity(hasAccent ? 0.3 : 0), radius: 16, y: 6)
    }
}

struct SpotProPillBadge: ViewModifier {
    var foreground: Color = SpotProColors.textPrimary

    func body(content: Content) -> some View {
        content
            .font(SpotProTypography.caption())
            .foregroundStyle(foreground)
            .padding(.horizontal, SpotProSpacing.sm)
            .padding(.vertical, SpotProSpacing.xs)
            .background {
                Capsule()
                    .fill(SpotProColors.pillFill)
            }
            .overlay {
                Capsule()
                    .strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5)
            }
    }
}

struct SpotProPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(SpotProTypography.headline())
            .foregroundStyle(SpotProColors.buttonForeground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, SpotProSpacing.lg)
            .background {
                Capsule()
                    .fill(SpotProColors.buttonFill.opacity(configuration.isPressed ? 0.85 : 1))
            }
    }
}

struct SpotProBackButton: View {
    var title: String = "Home"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 12, weight: .bold))
                Text(title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(SpotProColors.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background {
                Capsule()
                    .fill(SpotProColors.backgroundCard)
                    .overlay {
                        Capsule()
                            .strokeBorder(SpotProColors.borderSubtle, lineWidth: 0.5)
                    }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back to \(title)")
    }
}

struct SpotProNavBackLabel: View {
    var title: String = "Home"

    var body: some View {
        HStack(spacing: SpotProSpacing.xs) {
            Image(systemName: "chevron.left")
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(SpotProTypography.body())
        }
        .foregroundStyle(SpotProColors.textPrimary)
    }
}

struct SpotProStatusDot: View {
    let color: Color
    var size: CGFloat = 6

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .shadow(color: color.opacity(0.8), radius: 4)
    }
}

/// In-app brand mark — logo asset with optional spotPro wordmark.
struct SpotProBrandMark: View {
    enum Style {
        case iconOnly
        case wordmark
        case hero
    }

    var style: Style = .wordmark
    var iconSize: CGFloat = 44
    var titleSize: CGFloat = 38
    var subtitle: String? = nil

    var body: some View {
        switch style {
        case .iconOnly:
            logoImage

        case .wordmark:
            HStack(alignment: .center, spacing: SpotProSpacing.md) {
                logoImage
                wordmarkStack(titleFont: SpotProTypography.display(titleSize))
            }

        case .hero:
            VStack(spacing: SpotProSpacing.sm) {
                logoImage
                wordmarkStack(titleFont: SpotProTypography.display(titleSize))
            }
        }
    }

    private var logoImage: some View {
        Image("SpotProLogo")
            .resizable()
            .interpolation(.high)
            .aspectRatio(1, contentMode: .fit)
            .frame(width: iconSize, height: iconSize)
            .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.22, style: .continuous))
            .shadow(color: SpotProColors.neonGreen.opacity(0.35), radius: iconSize * 0.18)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func wordmarkStack(titleFont: Font) -> some View {
        VStack(alignment: style == .hero ? .center : .leading, spacing: SpotProSpacing.xs) {
            Text("spotPro")
                .font(titleFont)
                .foregroundStyle(SpotProColors.textPrimary)

            if let subtitle {
                Text(subtitle)
                    .font(SpotProTypography.caption())
                    .foregroundStyle(SpotProColors.textTertiary)
                    .multilineTextAlignment(style == .hero ? .center : .leading)
            }
        }
    }
}

extension View {
    func spotProPanel(
        cornerRadius: CGFloat = SpotProRadius.card,
        padding: CGFloat = SpotProSpacing.lg
    ) -> some View {
        modifier(SpotProPanel(cornerRadius: cornerRadius, padding: padding))
    }

    func spotProGlassCard(
        cornerRadius: CGFloat = SpotProRadius.card,
        accent: Color? = nil,
        borderAccent: Color? = nil,
        padding: CGFloat = SpotProSpacing.lg
    ) -> some View {
        modifier(SpotProGlassCard(cornerRadius: cornerRadius, accentColor: accent, borderAccent: borderAccent, padding: padding))
    }

    func spotProPill(foreground: Color = SpotProColors.textPrimary) -> some View {
        modifier(SpotProPillBadge(foreground: foreground))
    }
}
