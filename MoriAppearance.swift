import Foundation

/// A local material choice, independent of app theme, health and conversation.
/// Empty or invalid input retains the original pearl exactly. The selected
/// RGB is canonical sRGB; Metal uses it as pigment, not a painted flat disc.
struct MoriAppearance: Equatable {
    static let storageKey = "focusclock.mori.appearance.color.v1"
    static let pearl = MoriAppearance(storedHex: "")

    let storedHex: String
    let red: Float
    let green: Float
    let blue: Float
    var isCustom: Bool { !storedHex.isEmpty }

    init(storedHex raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = trimmed.hasPrefix("#") ? String(trimmed.dropFirst()) : trimmed
        guard digits.utf8.count == 6,
              digits.utf8.allSatisfy({ ($0 >= 48 && $0 <= 57) || ($0 >= 65 && $0 <= 70) || ($0 >= 97 && $0 <= 102) }),
              let packed = UInt32(digits, radix: 16) else {
            storedHex = ""
            red = 0.91; green = 0.93; blue = 0.97
            return
        }
        storedHex = String(format: "#%06X", packed)
        red = Float((packed >> 16) & 255) / 255
        green = Float((packed >> 8) & 255) / 255
        blue = Float(packed & 255) / 255
    }

    /// The native picker may return extended-gamut values; clamp to the
    /// representable persisted component range, never trap on invalid input.
    static func hex(red: Double, green: Double, blue: Double) -> String? {
        guard red.isFinite, green.isFinite, blue.isFinite else { return nil }
        func byte(_ component: Double) -> Int {
            Int((min(1, max(0, component)) * 255).rounded())
        }
        return String(format: "#%02X%02X%02X", byte(red), byte(green), byte(blue))
    }
}
