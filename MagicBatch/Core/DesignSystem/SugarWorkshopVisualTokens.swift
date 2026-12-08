import SwiftUI

enum SugarWorkshopTypography {
    private static let headingFace = "PadleCandy"
    private static let readingFace = "MerryCandy-Regular"

    static func displayHero() -> Font { .custom(headingFace, size: 34) }
    static func titleSection() -> Font { .custom(headingFace, size: 24) }
    static func titleCard() -> Font { .custom(headingFace, size: 18) }
    static func bodyReading() -> Font { .custom(readingFace, size: 16) }
    static func buttonLabel() -> Font { .custom(readingFace, size: 17) }
    static func labelCompact() -> Font { .custom(readingFace, size: 13) }
    static func numeralStat() -> Font { .custom(readingFace, size: 28) }
    static func captionQuiet() -> Font { .custom(readingFace, size: 12) }
    static func ingredientCode() -> Font { .custom(readingFace, size: 9) }
}

enum SugarWorkshopSpacing {
    static let tiny: CGFloat = 4
    static let compact: CGFloat = 8
    static let regular: CGFloat = 12
    static let comfortable: CGFloat = 16
    static let generous: CGFloat = 24
    static let expansive: CGFloat = 32
    static let buttonHeight: CGFloat = 54
    static let capsuleButtonHeight: CGFloat = 72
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
    static let card: CGFloat = 32
    static let imageWell: CGFloat = 20
    static let sheet: CGFloat = 30
    static let tabBar: CGFloat = 28
    static let boardCell: CGFloat = 14
}

private struct SugarWorkshopCalmAnimationKey: EnvironmentKey {
    static let defaultValue = false
}

private struct SugarWorkshopTabBarOverlapKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    var sugarWorkshopCalmAnimation: Bool {
        get { self[SugarWorkshopCalmAnimationKey.self] }
        set { self[SugarWorkshopCalmAnimationKey.self] = newValue }
    }

    var sugarWorkshopTabBarOverlap: CGFloat {
        get { self[SugarWorkshopTabBarOverlapKey.self] }
        set { self[SugarWorkshopTabBarOverlapKey.self] = newValue }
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
