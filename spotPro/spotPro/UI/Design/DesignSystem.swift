import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum SpotProColors {
    // FlightDeck-inspired palette
    static let backgroundPrimary = Color(red: 0.02, green: 0.02, blue: 0.03)
    static let backgroundSecondary = Color(red: 0.09, green: 0.09, blue: 0.10)
    static let backgroundElevated = Color(red: 0.11, green: 0.11, blue: 0.12)
    static let backgroundCard = Color(red: 0.16, green: 0.16, blue: 0.17)

    static let textPrimary = Color.white
    /// Body / secondary labels — bumped for dark backgrounds.
    static let textSecondary = Color(red: 0.82, green: 0.84, blue: 0.88)
    /// Captions, metadata, icons.
    static let textTertiary = Color(red: 0.62, green: 0.65, blue: 0.70)
    /// De-emphasized but still readable on black.
    static let textMuted = Color(red: 0.50, green: 0.54, blue: 0.60)

    static let border = Color.white.opacity(0.16)
    static let borderSubtle = Color.white.opacity(0.10)
    static let pillFill = Color.white.opacity(0.12)
    static let glassFill = Color(white: 0.10)
    static let glassStroke = Color.white.opacity(0.18)

    static let buttonFill = Color.white
    static let buttonForeground = Color.black

    // Primary neon accent (FlightDeck trails / live data)
    static let neonGreen = Color(red: 0.22, green: 0.98, blue: 0.48)
    static let neonGreenDim = Color(red: 0.22, green: 0.98, blue: 0.48).opacity(0.65)

    // Secondary warm accent (route progress, highlights)
    static let accentOrange = Color(red: 1.0, green: 0.55, blue: 0.12)
    static let accentOrangeDim = Color(red: 1.0, green: 0.55, blue: 0.12).opacity(0.55)

    static let accentGreen = neonGreen
    /// Light violet for low-confidence / tertiary highlights on dark UI.
    static let accentPurple = Color(red: 0.78, green: 0.62, blue: 1.0)
    static let accentRed = Color(red: 1.0, green: 0.38, blue: 0.40)
    /// Sky / info accent — light cyan instead of navy blue.
    static let accentSky = Color(red: 0.45, green: 0.78, blue: 1.0)

    static func confidenceAccent(_ confidence: Double) -> Color {
        switch confidence {
        case 0.75...: return neonGreen
        case 0.45..<0.75: return accentOrange
        default: return accentPurple
        }
    }

    static func airlineAccent(for aircraft: Aircraft, confidence: Double = 1) -> Color {
        AirlineBranding.accentColor(for: aircraft, confidence: confidence)
    }
}

// MARK: - Dark-mode legibility

extension Color {
    /// Lifts dark brand blues and navy tones so text stays readable on black backgrounds.
    func legibleOnDarkBackground(minLuminance: Double = 0.45) -> Color {
        #if canImport(UIKit)
        let ui = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return self }

        let luminance = 0.2126 * Double(r) + 0.7152 * Double(g) + 0.0722 * Double(b)
        guard luminance < minLuminance else { return self }

        // Mix toward white; stronger lift for very dark colors (airline navy).
        let lift = min(0.72, 0.38 + (minLuminance - luminance) * 0.9)
        return Color(
            red: Double(r) + (1 - Double(r)) * lift,
            green: Double(g) + (1 - Double(g)) * lift,
            blue: Double(b) + (1 - Double(b)) * lift,
            opacity: Double(a)
        )
        #else
        return self
        #endif
    }
}

enum SpotProTypography {
    static func display(_ size: CGFloat = 34) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func flightNumber(_ size: CGFloat = 28) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func airportCode(_ size: CGFloat = 24) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func headline() -> Font {
        .system(size: 17, weight: .semibold, design: .rounded)
    }

    static func body() -> Font {
        .system(size: 15, weight: .regular, design: .default)
    }

    static func caption() -> Font {
        .system(size: 12, weight: .medium, design: .default)
    }

    static func microCaps() -> Font {
        .system(size: 10, weight: .bold, design: .default)
    }

    static func mono() -> Font {
        .system(size: 12, weight: .medium, design: .monospaced)
    }

    static func telemetry() -> Font {
        .system(size: 13, weight: .semibold, design: .rounded)
    }
}

enum SpotProSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 28
}

enum SpotProRadius {
    static let card: CGFloat = 20
    static let sheet: CGFloat = 24
    static let pill: CGFloat = 100
    static let badge: CGFloat = 10
}

enum SpotProFormatters {
    static func flightNumber(from aircraft: Aircraft) -> String {
        let raw = aircraft.callsign?.trimmingCharacters(in: .whitespaces) ?? ""
        if !raw.isEmpty { return raw.uppercased() }
        return aircraft.icao24.uppercased()
    }

    static func airlineLabel(from aircraft: Aircraft) -> String? {
        if let airline = aircraft.airline, !airline.isEmpty { return airline }
        if let callsign = aircraft.callsign?.trimmingCharacters(in: .whitespaces),
           callsign.count >= 3 {
            return String(callsign.prefix(3)).uppercased()
        }
        return nil
    }

    static func altitude(_ meters: Double?) -> String {
        guard let meters else { return "—" }
        let feet = meters * 3.28084
        return String(format: "%.0f ft", feet)
    }

    static func altitudeMeters(_ meters: Double?) -> String {
        guard let meters else { return "—" }
        if meters >= 1000 {
            return String(format: "%.0f m", meters)
        }
        return String(format: "%.0f m", meters)
    }

    static func speedKnots(_ metersPerSecond: Double?) -> String {
        guard let mps = metersPerSecond else { return "—" }
        return String(format: "%.0f kt", mps * 1.94384)
    }

    static func speedKmh(_ metersPerSecond: Double?) -> String {
        guard let mps = metersPerSecond else { return "—" }
        return String(format: "%.0f km/h", mps * 3.6)
    }

    static func distance(_ meters: Double) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000)
        }
        return String(format: "%.0f m", meters)
    }

    static func route(origin: String?, destination: String?) -> String {
        let o = origin?.trimmingCharacters(in: .whitespaces).uppercased()
        let d = destination?.trimmingCharacters(in: .whitespaces).uppercased()
        switch (o?.isEmpty == false ? o : nil, d?.isEmpty == false ? d : nil) {
        case let (o?, d?):
            return "\(o) → \(d)"
        case let (o?, nil):
            return o
        case let (nil, d?):
            return "→ \(d)"
        default:
            return "—"
        }
    }

    static func hasRoute(origin: String?, destination: String?) -> Bool {
        let o = origin?.trimmingCharacters(in: .whitespaces) ?? ""
        let d = destination?.trimmingCharacters(in: .whitespaces) ?? ""
        return !o.isEmpty && !d.isEmpty
    }

    static func heading(_ degrees: Double?) -> String {
        guard let degrees else { return "—" }
        return String(format: "%.0f°", AngleMath.normalize360(degrees))
    }
}
