import SwiftUI
import Combine

struct SugarWorkshopSplashScreen: View {
    @ObservedObject var presenter: SugarWorkshopLaunchPresenter
    @EnvironmentObject private var container: SugarWorkshopDependencyContainer
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    var body: some View {
        VStack(spacing: SugarWorkshopSpacing.generous) {
            Spacer(minLength: SugarWorkshopSpacing.generous)
            SugarWorkshopAssetSlot(
                assetCatalogName: "SugarWorkshopSplashEmblem",
                emojiFallback: "🍰",
                width: verticalSizeClass == .compact ? 72 : 120,
                height: verticalSizeClass == .compact ? 72 : 120
            )
            .accessibilityLabel("Magic Batch")
            Text("\(presenter.percent) percent")
                .font(SugarWorkshopTypography.numeralStat())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .animation(SugarWorkshopMotion.resolved(SugarWorkshopMotion.progressChange, reduceMotion: reduceMotion, calm: calmAnimation), value: presenter.percent)
            splashFailure
            Spacer(minLength: SugarWorkshopSpacing.generous)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sugarWorkshopScreenBackground()
    }

    @ViewBuilder
    private var splashFailure: some View {
        if presenter.failure.isEmpty == false {
            SugarWorkshopFailureBanner(message: presenter.failure)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopPrimaryButton(title: "Retry") { presenter.retry(container: container) }
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        }
    }
}
