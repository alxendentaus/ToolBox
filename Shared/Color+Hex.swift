import SwiftUI

extension Color {
    /// 从十六进制字符串(如 #5B84FF)构造 Color
    init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: .alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&value)

        let r, g, b: Double
        switch sanitized.count {
        case 6:
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
        default:
            r = 0.36; g = 0.52; b = 1.0
        }
        self.init(red: r, green: g, blue: b)
    }
}
