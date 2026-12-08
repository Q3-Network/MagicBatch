import SwiftUI

enum SugarWorkshopTypography {
    static func displayHero() -> Font { .system(size: 34, weight: .bold, design: .rounded) }
    static func titleSection() -> Font { .system(size: 24, weight: .bold, design: .rounded) }
    static func titleCard() -> Font { .system(size: 18, weight: .semibold, design: .rounded) }
    static func bodyReading() -> Font { .system(size: 16, weight: .regular, design: .rounded) }
    static func buttonLabel() -> Font { .system(size: 17, weight: .bold, design: .rounded) }
    static func labelCompact() -> Font { .system(size: 13, weight: .semibold, design: .rounded) }
    static func numeralStat() -> Font { .system(size: 28, weight: .heavy, design: .rounded) }
    static func captionQuiet() -> Font { .system(size: 12, weight: .medium, design: .rounded) }
    static func ingredientCode() -> Font { .system(size: 9, weight: .bold, design: .rounded) }
}

enum SugarWorkshopSpacing {
    static let tiny: CGFloat = 4
    static let compact: CGFloat = 8
    static let regular: CGFloat = 12
    static let comfortable: CGFloat = 16
    static let generous: CGFloat = 24
    static let expansive: CGFloat = 32
    static let buttonHeight: CGFloat = 54
    static let tabBarHeight: CGFloat = 74
    static let iconContainer: CGFloat = 48
    static let cardMinHeight: CGFloat = 120
    static let statTileHeight: CGFloat = 108
    static let levelCardHeight: CGFloat = 132
}

enum SugarWorkshopCornerRadius {
    static let iconContainer: CGFloat = 14
    static let button: CGFloat = 18
    static let chip: CGFloat = 16
    static let card: CGFloat = 24
    static let imageWell: CGFloat = 20
    static let sheet: CGFloat = 30
    static let tabBar: CGFloat = 28
    static let boardCell: CGFloat = 14
}

private struct SugarWorkshopCalmAnimationKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var sugarWorkshopCalmAnimation: Bool {
        get { self[SugarWorkshopCalmAnimationKey.self] }
        set { self[SugarWorkshopCalmAnimationKey.self] = newValue }
    }
}

enum SugarWorkshopInterfaceMotionScale {
    static let tabSelection = Animation.spring(response: 0.28, dampingFraction: 0.78)
    static let buttonPress = Animation.spring(response: 0.22, dampingFraction: 0.7)
    static let cardPress = Animation.spring(response: 0.26, dampingFraction: 0.74)
    static let sheetAppearance = Animation.spring(response: 0.36, dampingFraction: 0.86)
    static let onboardingStep = Animation.spring(response: 0.42, dampingFraction: 0.84)
    static let progressChange = Animation.spring(response: 0.5, dampingFraction: 0.9)
    static let emptyStateCall = Animation.spring(response: 0.3, dampingFraction: 0.62)
    static let boardResolve = Animation.spring(response: 0.38, dampingFraction: 0.82)

    static func resolved(_ animation: Animation, reduceMotion: Bool, calm: Bool) -> Animation? {
        if reduceMotion || calm { return nil }
        return animation
    }
}
