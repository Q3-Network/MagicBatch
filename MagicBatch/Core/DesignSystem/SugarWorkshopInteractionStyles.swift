import SwiftUI

struct SugarWorkshopSoftLiftShadow: ViewModifier {
    func body(content: Content) -> some View {
        content.shadow(color: SugarWorkshopSemanticColor.elevationShadow, radius: 14, y: 8)
    }
}

extension View {
    func sugarWorkshopSoftLift() -> some View {
        modifier(SugarWorkshopSoftLiftShadow())
    }

    func sugarWorkshopRestAffordance(fill: Color = SugarWorkshopSemanticColor.cardSurface, radius: CGFloat = SugarWorkshopCornerRadius.card) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(fill)
        )
    }

    func sugarWorkshopScreenBackground() -> some View {
        background(SugarWorkshopSemanticColor.screenBackground.ignoresSafeArea())
    }
}

struct SugarWorkshopSurfacePressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay(SugarWorkshopSemanticColor.pressScrim.opacity(configuration.isPressed ? 1 : 0))
            .animation(
                SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.buttonPress, reduceMotion: reduceMotion, calm: calmAnimation),
                value: configuration.isPressed
            )
    }
}

struct SugarWorkshopCardPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay(SugarWorkshopSemanticColor.pressScrim.opacity(configuration.isPressed ? 1 : 0))
            .scaleEffect(configuration.isPressed && !reduceMotion && !calmAnimation ? 0.985 : 1)
            .animation(
                SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.cardPress, reduceMotion: reduceMotion, calm: calmAnimation),
                value: configuration.isPressed
            )
    }
}

struct SugarWorkshopPrimarySectionTabPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion && !calmAnimation ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(
                SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.tabSelection, reduceMotion: reduceMotion, calm: calmAnimation),
                value: configuration.isPressed
            )
    }
}

struct SugarWorkshopEmptyCallPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay(SugarWorkshopSemanticColor.pressScrim.opacity(configuration.isPressed ? 1 : 0))
            .scaleEffect(configuration.isPressed && !reduceMotion && !calmAnimation ? 0.96 : 1)
            .animation(
                SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.emptyStateCall, reduceMotion: reduceMotion, calm: calmAnimation),
                value: configuration.isPressed
            )
    }
}

struct SugarWorkshopScrollEdgeFade: ViewModifier {
    func body(content: Content) -> some View {
        content.mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 0.08),
                    .init(color: .black, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

extension View {
    func sugarWorkshopScrollEdgeFade() -> some View {
        modifier(SugarWorkshopScrollEdgeFade())
    }
}
