import SwiftUI
import Combine

struct SugarWorkshopSplashScreen: View {
    @ObservedObject var presenter: SugarWorkshopLaunchPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        VStack(spacing: SugarWorkshopSpacing.generous) {
            Spacer(minLength: SugarWorkshopSpacing.generous)
            SugarWorkshopFittedCatalogImage(
                assetCatalogName: "Splash Screen",
                height: verticalSizeClass == .compact ? 88 : 168,
                emojiFallback: "🍰"
            )
            .padding(.horizontal, SugarWorkshopSpacing.expansive)
            .accessibilityLabel("Magic Batch")
            Text("\(presenter.percent) percent")
                .font(SugarWorkshopTypography.numeralStat())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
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
