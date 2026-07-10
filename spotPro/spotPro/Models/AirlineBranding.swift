import SwiftUI

struct AirlineBrand: Equatable, Sendable {
    let primary: Color
    let secondary: Color?
    let monogram: String?

    init(primaryHex: String, secondaryHex: String? = nil, monogram: String? = nil) {
        self.primary = Color(hex: primaryHex)
        self.secondary = secondaryHex.map { Color(hex: $0) }
        self.monogram = monogram
    }

    var accent: Color { secondary ?? primary }

    /// Text and icon accent safe on near-black backgrounds.
    var displayAccent: Color { accent.legibleOnDarkBackground() }

    /// Border / glow tint derived from brand primary.
    var displayBorder: Color { primary.legibleOnDarkBackground(minLuminance: 0.32) }
}

enum AirlineBranding {
    private static let prefixMap: [String: AirlineBrand] = [
        "DAL": AirlineBrand(primaryHex: "#003366", secondaryHex: "#C01933", monogram: "Δ"),
        "UAL": AirlineBrand(primaryHex: "#0039A6", monogram: "U"),
        "AAL": AirlineBrand(primaryHex: "#0078D2", monogram: "A"),
        "SWA": AirlineBrand(primaryHex: "#304CB2", secondaryHex: "#FFB81C", monogram: "W"),
        "JBU": AirlineBrand(primaryHex: "#003087", monogram: "B"),
        "ASA": AirlineBrand(primaryHex: "#01426A", monogram: "AS"),
        "NKS": AirlineBrand(primaryHex: "#FFC72C", monogram: "NK"),
        "FFT": AirlineBrand(primaryHex: "#359D4A", monogram: "F"),
        "ACA": AirlineBrand(primaryHex: "#F01428", monogram: "AC"),
        "BAW": AirlineBrand(primaryHex: "#075AAA", monogram: "BA"),
        "DLH": AirlineBrand(primaryHex: "#05164D", monogram: "LH"),
        "RYR": AirlineBrand(primaryHex: "#073590", monogram: "FR"),
    ]

    private static let nameMap: [String: AirlineBrand] = [
        "delta": AirlineBrand(primaryHex: "#003366", secondaryHex: "#C01933", monogram: "Δ"),
        "united": AirlineBrand(primaryHex: "#0039A6", monogram: "U"),
        "american": AirlineBrand(primaryHex: "#0078D2", monogram: "A"),
        "southwest": AirlineBrand(primaryHex: "#304CB2", secondaryHex: "#FFB81C", monogram: "W"),
        "jetblue": AirlineBrand(primaryHex: "#003087", monogram: "B"),
        "alaska": AirlineBrand(primaryHex: "#01426A", monogram: "AS"),
        "spirit": AirlineBrand(primaryHex: "#FFC72C", monogram: "NK"),
        "frontier": AirlineBrand(primaryHex: "#359D4A", monogram: "F"),
        "air canada": AirlineBrand(primaryHex: "#F01428", monogram: "AC"),
        "british airways": AirlineBrand(primaryHex: "#075AAA", monogram: "BA"),
        "lufthansa": AirlineBrand(primaryHex: "#05164D", monogram: "LH"),
        "ryanair": AirlineBrand(primaryHex: "#073590", monogram: "FR"),
    ]

    static func brand(for aircraft: Aircraft) -> AirlineBrand? {
        if let airline = aircraft.airline?.trimmingCharacters(in: .whitespaces), !airline.isEmpty {
            let key = airline.lowercased()
            if let brand = nameMap[key] { return brand }
            for (name, brand) in nameMap where key.contains(name) {
                return brand
            }
        }

        if let callsign = aircraft.callsign?.trimmingCharacters(in: .whitespaces).uppercased(),
           callsign.count >= 3 {
            let prefix = String(callsign.prefix(3))
            if let brand = prefixMap[prefix] { return brand }
        }

        return nil
    }

    static func accentColor(for aircraft: Aircraft, confidence: Double) -> Color {
        if let brand = brand(for: aircraft) {
            return brand.displayAccent
        }
        return SpotProColors.confidenceAccent(confidence)
    }

    static func monogram(for aircraft: Aircraft) -> String? {
        brand(for: aircraft)?.monogram
    }
}

private extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r, g, b: Double
        switch hex.count {
        case 6:
            r = Double((int >> 16) & 0xFF) / 255
            g = Double((int >> 8) & 0xFF) / 255
            b = Double(int & 0xFF) / 255
        default:
            r = 1; g = 1; b = 1
        }
        self.init(red: r, green: g, blue: b)
    }
}
