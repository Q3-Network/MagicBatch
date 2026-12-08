import SwiftUI
import Combine
import UIKit

struct SugarWorkshopFixedHeader<Trailing: View>: View {
    let title: String
    var subtitle: String?
    var onBack: (() -> Void)?
    private let trailing: Trailing

    init(title: String, subtitle: String? = nil, onBack: (() -> Void)? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
            if let onBack {
                SugarWorkshopBackControl(action: onBack)
            }
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                Text(title)
                    .font(SugarWorkshopTypography.titleSection())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle, subtitle.isEmpty == false {
                    Text(subtitle)
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: SugarWorkshopSpacing.compact)
            trailing
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.compact)
        .padding(.bottom, SugarWorkshopSpacing.regular)
        .background {
            LinearGradient(
                colors: [
                    SugarWorkshopSemanticColor.headerSurface.opacity(0.92),
                    SugarWorkshopSemanticColor.headerSurface.opacity(0.45),
                    SugarWorkshopSemanticColor.headerSurface.opacity(0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        }
    }
}

extension SugarWorkshopFixedHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, onBack: (() -> Void)? = nil) {
        self.init(title: title, subtitle: subtitle, onBack: onBack) { EmptyView() }
    }
}

enum SugarWorkshopHeaderSurface {
    static let fill = SugarWorkshopSemanticColor.headerSurface
}

struct SugarWorkshopBackControl: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Back")
                .font(SugarWorkshopTypography.labelCompact())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .padding(.horizontal, SugarWorkshopSpacing.regular)
                .frame(height: 36)
                .sugarWorkshopRestAffordance(fill: SugarWorkshopSemanticColor.raisedSurface, radius: SugarWorkshopCornerRadius.chip)
        }
        .buttonStyle(SugarWorkshopSurfacePressButtonStyle(radius: SugarWorkshopCornerRadius.chip))
        .accessibilityLabel("Back")
    }
}

struct SugarWorkshopScreenScaffold<Content: View>: View {
    let title: String
    var subtitle: String?
    var onBack: (() -> Void)?
    var sceneAssetName: String
    private let content: Content

    init(title: String, subtitle: String? = nil, onBack: (() -> Void)? = nil, sceneAssetName: String = "Candy Kitchen", @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.onBack = onBack
        self.sceneAssetName = sceneAssetName
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            SugarWorkshopFixedHeader(title: title, subtitle: subtitle, onBack: onBack)
            SugarWorkshopFadedScroll {
                content
            }
        }
        .background { SugarWorkshopSceneBackground(assetCatalogName: sceneAssetName) }
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct SugarWorkshopFadedScroll<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            content
                .padding(.top, SugarWorkshopSpacing.compact)
                .padding(.bottom, SugarWorkshopSpacing.regular)
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .ignoresSafeArea(.container, edges: .bottom)
    }
}

struct SugarWorkshopPrimaryButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        Button(action: {
            SugarWorkshopHapticFeedback.playSelection(enabled: applicationState.hapticFeedbackEnabled)
            action()
        }) {
            SugarWorkshopButtonArtwork(assetCatalogName: "Primary Button", fallback: SugarWorkshopSemanticColor.primaryAction)
                .overlay {
                    Text(title)
                        .font(SugarWorkshopTypography.buttonLabel())
                        .foregroundStyle(SugarWorkshopSemanticColor.buttonLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .frame(maxWidth: 190)
                        .padding(.horizontal, SugarWorkshopSpacing.compact)
                }
                .sugarWorkshopSoftLift()
        }
        .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }
}

struct SugarWorkshopSecondaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SugarWorkshopButtonArtwork(assetCatalogName: "Secondary Button", fallback: SugarWorkshopSemanticColor.secondaryAction)
                .overlay {
                    Text(title)
                        .font(SugarWorkshopTypography.buttonLabel())
                        .foregroundStyle(SugarWorkshopSemanticColor.buttonLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .frame(maxWidth: 190)
                        .padding(.horizontal, SugarWorkshopSpacing.compact)
                }
        }
        .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
    }
}

struct SugarWorkshopCardSurface<Content: View>: View {
    var minHeight: CGFloat
    private let content: Content

    init(minHeight: CGFloat = SugarWorkshopSpacing.cardMinHeight, @ViewBuilder content: () -> Content) {
        self.minHeight = minHeight
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
            .padding(SugarWorkshopSpacing.comfortable)
            .sugarWorkshopRestAffordance()
    }
}

struct SugarWorkshopSectionSeparator: View {
    var body: some View {
        Rectangle()
            .fill(SugarWorkshopSemanticColor.separator)
            .frame(height: 1)
    }
}

struct SugarWorkshopFailureBanner: View {
    let message: String

    var body: some View {
        Text(message)
            .font(SugarWorkshopTypography.bodyReading())
            .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(SugarWorkshopSpacing.regular)
            .background(
                RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.button, style: .continuous)
                    .fill(SugarWorkshopSemanticColor.warningSurface)
            )
    }
}

struct SugarWorkshopLoadingIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation
    @State private var spinning = false

    var body: some View {
        SugarWorkshopAssetSlot(
            assetCatalogName: "Splash Screen",
            emojiFallback: "🍰",
            width: 36,
            height: 36
        )
        .rotationEffect(reduceMotion || calmAnimation ? .zero : .degrees(spinning ? 360 : 0))
        .animation(
            SugarWorkshopInterfaceMotionScale.resolved(
                .linear(duration: 1.2).repeatForever(autoreverses: false),
                reduceMotion: reduceMotion,
                calm: calmAnimation
            ),
            value: spinning
        )
        .onAppear { spinning = true }
        .accessibilityLabel("Working")
    }
}

struct SugarWorkshopEmptyIconWell: View {
    let assetCatalogName: String
    let emoji: String

    var body: some View {
        SugarWorkshopAssetSlot(
            assetCatalogName: assetCatalogName,
            emojiFallback: emoji,
            width: 44,
            height: 44
        )
        .frame(width: SugarWorkshopSpacing.iconContainer + 16, height: SugarWorkshopSpacing.iconContainer + 16)
        .background(
            RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.iconContainer, style: .continuous)
                .fill(SugarWorkshopSemanticColor.raisedSurface)
        )
    }
}

struct SugarWorkshopEmptyTitleText: View {
    let text: String

    var body: some View {
        Text(text)
            .font(SugarWorkshopTypography.titleCard())
            .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            .multilineTextAlignment(.center)
    }
}

struct SugarWorkshopEmptyMessageText: View {
    let text: String

    var body: some View {
        Text(text)
            .font(SugarWorkshopTypography.bodyReading())
            .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            .multilineTextAlignment(.center)
    }
}

struct SugarWorkshopConfirmationOverlay: View {
    let title: String
    let message: String
    let confirmTitle: String
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            Text(title)
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Text(message)
                .font(SugarWorkshopTypography.bodyReading())
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            SugarWorkshopPrimaryButton(title: confirmTitle, action: onConfirm)
            SugarWorkshopSecondaryButton(title: "Cancel", action: onCancel)
        }
        .padding(SugarWorkshopSpacing.expansive)
        .background(
            SugarWorkshopCatalogPlate(
                assetCatalogName: "Popup Frame",
                fallback: SugarWorkshopSemanticColor.screenBackground,
                topFraction: 0.18,
                bottomFraction: 0.16,
                sideFraction: 0.12
            )
        )
        .padding(SugarWorkshopSpacing.comfortable)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SugarWorkshopSemanticColor.primaryText.opacity(0.28).ignoresSafeArea())
    }
}
