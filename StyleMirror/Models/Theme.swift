import SwiftUI

enum SM {
    // MARK: - Colors
    enum Colors {
        static let background = Color(red: 0.98, green: 0.98, blue: 0.98)
        static let surface = Color.white
        static let surfaceAlt = Color(red: 0.96, green: 0.96, blue: 0.96)
        static let text = Color(red: 0.1, green: 0.1, blue: 0.1)
        static let textSecondary = Color(red: 0.42, green: 0.42, blue: 0.42)
        static let textTertiary = Color(red: 0.62, green: 0.62, blue: 0.62)
        static let accent = Color(red: 0.176, green: 0.176, blue: 0.176)
        static let border = Color(red: 0.92, green: 0.92, blue: 0.92)
        static let success = Color(red: 0.20, green: 0.78, blue: 0.35)
        static let error = Color(red: 1.0, green: 0.23, blue: 0.19)
    }

    // MARK: - Spacing
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let xxl: CGFloat = 48
    }

    // MARK: - Radius
    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
    }
}
