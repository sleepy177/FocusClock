import SwiftUI
import UIKit

/// Chooses black or white foreground content for a solid colored surface.
func focusContrastForeground(for background: Color, colorScheme: ColorScheme) -> Color {
    let style: UIUserInterfaceStyle = colorScheme == .dark ? .dark : .light
    let resolved = UIColor(background).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 1
    guard resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
        return colorScheme == .dark ? .white : .black
    }
    func linear(_ component: CGFloat) -> Double {
        let value = Double(min(max(component, 0), 1))
        return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }
    let luminance = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    return luminance > 0.179 ? .black : .white
}

/// Keeps accent-colored labels only when they meet WCAG AA contrast against the system surface.
func focusReadableAccent(for accent: Color, colorScheme: ColorScheme) -> Color {
    let style: UIUserInterfaceStyle = colorScheme == .dark ? .dark : .light
    let resolved = UIColor(accent).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 1
    guard resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return .primary }
    func linear(_ component: CGFloat) -> Double {
        let value = Double(min(max(component, 0), 1))
        return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }
    let luminance = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    let surfaceLuminance = colorScheme == .dark ? 0.0 : 1.0
    let contrast = (max(luminance, surfaceLuminance) + 0.05) / (min(luminance, surfaceLuminance) + 0.05)
    return contrast >= 4.5 ? accent : .primary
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
        guard contrast(against: surface) < minimum else { return self }
        let neutral: Double = dark ? 1 : 0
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

/// Uses adaptive primary text on Liquid Glass, and a contrast-selected color on opaque fallback fills.
func focusSurfaceForeground(for tint: Color?, useLiquidGlass: Bool, colorScheme: ColorScheme) -> Color {
    if useLiquidGlass {
        if #available(iOS 26.0, *) { return .primary }
    }
    guard let tint else { return .primary }
    return focusContrastForeground(for: tint, colorScheme: colorScheme)
}
