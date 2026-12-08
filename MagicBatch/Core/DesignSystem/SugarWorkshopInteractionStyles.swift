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
        background {
            SugarWorkshopPanelShape(radius: radius)
                .fill(.ultraThinMaterial)
                .overlay {
                    SugarWorkshopPanelShape(radius: radius)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.62), fill.opacity(0.22)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .sugarWorkshopSoftLift()
        }
    }

    func sugarWorkshopScreenBackground() -> some View {
        background(SugarWorkshopSemanticColor.screenBackground.ignoresSafeArea())
    }
}

struct SugarWorkshopPanelShape: Shape {
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        UnevenRoundedRectangle(
            topLeadingRadius: radius,
            bottomLeadingRadius: max(10, radius * 0.34),
            bottomTrailingRadius: radius,
            topTrailingRadius: max(10, radius * 0.34),
            style: .continuous
        ).path(in: rect)
    }
}

struct SugarWorkshopSurfacePressButtonStyle: ButtonStyle {
    var radius: CGFloat = SugarWorkshopCornerRadius.chip
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                SugarWorkshopPanelShape(radius: radius)
                    .fill(SugarWorkshopSemanticColor.pressScrim.opacity(configuration.isPressed ? 1 : 0))
            }
            .animation(
                SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.buttonPress, reduceMotion: reduceMotion, calm: calmAnimation),
                value: configuration.isPressed
            )
    }
}

struct SugarWorkshopCapsulePressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion && !calmAnimation ? 0.97 : 1)
            .animation(
                SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.buttonPress, reduceMotion: reduceMotion, calm: calmAnimation),
                value: configuration.isPressed
            )
    }
}

struct SugarWorkshopCardPressButtonStyle: ButtonStyle {
    var radius: CGFloat = SugarWorkshopCornerRadius.card
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                SugarWorkshopPanelShape(radius: radius)
                    .fill(SugarWorkshopSemanticColor.pressScrim.opacity(configuration.isPressed ? 1 : 0))
            }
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
    var radius: CGFloat = SugarWorkshopCornerRadius.card
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                SugarWorkshopPanelShape(radius: radius)
                    .fill(SugarWorkshopSemanticColor.pressScrim.opacity(configuration.isPressed ? 1 : 0))
            }
            .scaleEffect(configuration.isPressed && !reduceMotion && !calmAnimation ? 0.96 : 1)
            .animation(
                SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.emptyStateCall, reduceMotion: reduceMotion, calm: calmAnimation),
                value: configuration.isPressed
            )
    }
}

struct SugarWorkshopScrollEdgeFade: ViewModifier {
    var bottomFraction: CGFloat = 0

    func body(content: Content) -> some View {
        content.mask(
            LinearGradient(
                stops: stops,
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private var stops: [Gradient.Stop] {
        let lowerOpaque = max(0.08, 1 - bottomFraction)
        var marks = [
            Gradient.Stop(color: .clear, location: 0),
            Gradient.Stop(color: .black, location: 0.08),
            Gradient.Stop(color: .black, location: lowerOpaque)
        ]
        if bottomFraction > 0 {
            marks.append(Gradient.Stop(color: .clear, location: 1))
        }
        return marks
    }
}

extension View {
    func sugarWorkshopScrollEdgeFade(bottomFraction: CGFloat = 0) -> some View {
        modifier(SugarWorkshopScrollEdgeFade(bottomFraction: bottomFraction))
    }
}
