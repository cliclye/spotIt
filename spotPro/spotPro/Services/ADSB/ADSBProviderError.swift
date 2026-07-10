import Foundation

enum ADSBProviderError: Error, LocalizedError {
    case invalidURL
    case badResponse
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid ADS-B API URL."
        case .badResponse:
            return "ADS-B provider returned an invalid response."
        case .httpStatus(let code):
            return "ADS-B provider error (HTTP \(code))."
        }
    }

    var isRateLimited: Bool {
        if case .httpStatus(let code) = self {
            return code == 429
        }
        return false
    }

    static func isRateLimit(_ error: Error) -> Bool {
        if let provider = error as? ADSBProviderError {
            return provider.isRateLimited
        }
        let message = error.localizedDescription.lowercased()
        return message.contains("429") || message.contains("rate limit")
    }
}
