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

/// Uses adaptive primary text on Liquid Glass, and a contrast-selected color on opaque fallback fills.
func focusSurfaceForeground(for tint: Color?, useLiquidGlass: Bool, colorScheme: ColorScheme) -> Color {
    if useLiquidGlass {
        if #available(iOS 26.0, *) { return .primary }
    }
    guard let tint else { return .primary }
    return focusContrastForeground(for: tint, colorScheme: colorScheme)
}
