import SwiftUI

enum Typography {
    static let display = Font.system(.largeTitle, design: .serif).weight(.medium)
    static let title = Font.system(.title2, design: .serif).weight(.medium)
    static let plantName = Font.system(.title3, design: .serif).weight(.medium)
    static let body = Font.system(.body, design: .default)
    static let callout = Font.system(.callout, design: .default)
    static let caption = Font.system(.caption, design: .default).weight(.medium)

    static var careLabel: Font {
        Font.system(.caption2, design: .default).weight(.semibold)
    }
}

struct CareLabel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(Typography.careLabel)
            .tracking(1.1)
            .textCase(.uppercase)
            .foregroundStyle(Palette.inkMuted)
    }
}

extension View {
    func careLabelStyle() -> some View {
        modifier(CareLabel())
    }

    func planetScreen() -> some View {
        self
            .foregroundStyle(Palette.ink)
            .background(Palette.background.ignoresSafeArea())
    }
}
