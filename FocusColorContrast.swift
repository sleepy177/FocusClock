import SwiftUI
import UIKit

/// Resolves a theme color in the current appearance. Do not choose ink
/// merely from the screen color scheme: native tinted glass can be bright
/// in dark mode too.
private func focusRGB(_ color: Color, scheme: ColorScheme) -> FocusIndicatorColor? {
    let style: UIUserInterfaceStyle = scheme == .dark ? .dark : .light
    let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 1
    guard resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return nil }
    return FocusIndicatorColor(red: Double(red), green: Double(green), blue: Double(blue))
}

/// Chooses black or white foreground content for a solid colored surface.
func focusContrastForeground(for background: Color, colorScheme: ColorScheme) -> Color {
    guard let rgb = focusRGB(background, scheme: colorScheme) else { return .primary }
    return rgb.prefersDarkInk ? .black : .white
}

/// Keep accent text readable on representative content materials, not
/// only on idealized black and white. A small hue-preserving adjustment
/// is preferable to replacing an otherwise useful accent with black.
func focusReadableAccent(for accent: Color, colorScheme: ColorScheme) -> Color {
    guard let rgb = focusRGB(accent, scheme: colorScheme) else { return .primary }
    let ink = rgb.readableText(dark: colorScheme == .dark)
    return Color(red: ink.red, green: ink.green, blue: ink.blue)
}

/// Focus outlines are non-text indicators. Keep the selected hue whenever
/// it has enough contrast; if not, move only as far toward the contrasting
/// neutral as necessary. A full-opacity stroke avoids erasing contrast.
struct FocusIndicatorColor {
    let red: Double
    let green: Double
    let blue: Double

    var luminance: Double {
        func linear(_ value: Double) -> Double {
            let v = min(1, max(0, value))
            return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    func contrast(against surface: Double) -> Double {
        (max(luminance, surface) + 0.05) / (min(luminance, surface) + 0.05)
    }

    func accessible(dark: Bool, increased: Bool) -> Self {
        // Conservative representative material tones, rather than using the
        // idealized white/black text contrast surface for an input outline.
        let surface: Double = dark ? 0.045 : 0.90
        let minimum: Double = increased ? 4.5 : 3.0
        return adjusted(against: surface, minimum: minimum, toward: dark ? 1 : 0)
    }

    var prefersDarkInk: Bool { contrast(against: 0) >= contrast(against: 1) }

    // Observed native content cards are about RGB 236 in light and 56
    // in dark appearance. Include a small margin for material variation.
    static func textSurface(dark: Bool) -> Double { dark ? 0.055 : 0.82 }

    func readableText(dark: Bool) -> Self {
        adjusted(against: Self.textSurface(dark: dark), minimum: 4.5, toward: dark ? 1 : 0)
    }

    private func adjusted(against surface: Double, minimum: Double, toward neutral: Double) -> Self {
        guard contrast(against: surface) < minimum else { return self }
        func mixed(_ t: Double) -> Self {
            Self(red: red + (neutral - red) * t,
                 green: green + (neutral - green) * t,
                 blue: blue + (neutral - blue) * t)
        }
        var low = 0.0, high = 1.0
        for _ in 0..<16 {
            let mid = (low + high) / 2
            if mixed(mid).contrast(against: surface) >= minimum { high = mid }
            else { low = mid }
        }
        return mixed(high)
    }
}

func focusIndicatorInk(for accent: Color, colorScheme: ColorScheme, increased: Bool) -> Color {
    let style: UIUserInterfaceStyle = colorScheme == .dark ? .dark : .light
    let resolved = UIColor(accent).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
    guard resolved.getRed(&r, green: &g, blue: &b, alpha: &a) else { return .primary }
    let ink = FocusIndicatorColor(red: Double(r), green: Double(g), blue: Double(b))
        .accessible(dark: colorScheme == .dark, increased: increased)
    return Color(red: ink.red, green: ink.green, blue: ink.blue)
}

/// Untinted glass uses adaptive primary ink. Saturated action tints keep
/// contrast-selected ink on both native glass and the nearly opaque
/// fallback; native capture shows that dark mode does not darken them.
func focusSurfaceForeground(for tint: Color?, useLiquidGlass: Bool, colorScheme: ColorScheme) -> Color {
    guard let tint else { return .primary }
    return focusContrastForeground(for: tint, colorScheme: colorScheme)
}
