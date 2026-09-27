import SwiftUI
import UIKit

enum Palette {
    static let background = Color(light: UIColor(hex: 0xF4EFE6), dark: UIColor(hex: 0x1C221C))
    static let surface = Color(light: UIColor(hex: 0xFAF7F1), dark: UIColor(hex: 0x262E26))
    static let ink = Color(light: UIColor(hex: 0x2C2A26), dark: UIColor(hex: 0xF4EFE6))
    static let inkMuted = Color(light: UIColor(hex: 0x6B675E), dark: UIColor(hex: 0xA8A49A))
    static let leaf = Color(light: UIColor(hex: 0x5E7A62), dark: UIColor(hex: 0x8FAF8C))
    static let onLeaf = Color(light: UIColor(hex: 0xF4EFE6), dark: UIColor(hex: 0x1C221C))
    static let clay = Color(light: UIColor(hex: 0xC2714F), dark: UIColor(hex: 0xE08A68))
    static let onClay = Color(light: UIColor(hex: 0xFFF8F4), dark: UIColor(hex: 0x2A1610))
    static let danger = Color(light: UIColor(hex: 0xB3261E), dark: UIColor(hex: 0xF2B8B5))
    static let hairline = Color(light: UIColor(hex: 0xD4CBB8), dark: UIColor(hex: 0x3D473D))
}

enum ThemeMetrics {
    static let padding: CGFloat = 22
    static let photoRadius: CGFloat = 20
    static let cardRadius: CGFloat = 16
}

extension Color {
    init(light: UIColor, dark: UIColor) {
        self.init(
            uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark ? dark : light
            }
        )
    }
}

extension UIColor {
    convenience init(hex: UInt, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
