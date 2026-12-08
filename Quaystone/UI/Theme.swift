import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }

    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

enum Brand {
    static let navy = Color(hex: 0x0B2545)
    static let navyLight = Color(hex: 0x13315C)
    static let teal = Color(hex: 0x14B8C6)
    static let tealDark = Color(hex: 0x0B7C87)
    static let mist = Color(hex: 0xF5F8FB)
}

enum Palette {
    static let primary = Color.adaptive(light: 0x0B2545, dark: 0x7AD9E1)
    static let onPrimary = Color.adaptive(light: 0xFFFFFF, dark: 0x00363B)
    static let secondary = Color.adaptive(light: 0x0B7C87, dark: 0x4FCBD6)
    static let background = Color.adaptive(light: 0xF5F8FB, dark: 0x07182E)
    static let surface = Color.adaptive(light: 0xFFFFFF, dark: 0x0D2340)
    static let onSurface = Color.adaptive(light: 0x14233A, dark: 0xE3EAF3)
    static let onSurfaceVariant = Color.adaptive(light: 0x475A73, dark: 0xB4C2D4)
    static let outline = Color.adaptive(light: 0x8A99AD, dark: 0x7F90A8)
    static let outlineVariant = Color.adaptive(light: 0xD3DCE7, dark: 0x2A4363)
    static let error = Color.adaptive(light: 0xB3261E, dark: 0xF2B8B5)
}
