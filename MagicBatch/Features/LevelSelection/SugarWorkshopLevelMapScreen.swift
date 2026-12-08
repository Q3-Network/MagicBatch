import SwiftUI
import Combine

final class SugarWorkshopLevelMapPresenter: ObservableObject {
    @Published var levels: [SugarWorkshopStoredLevelProgressEntry] = []
    @Published var chapter = 1
    @Published var notice = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        levels = (try? container.levels?.all()) ?? []
    }

    func stars(for identifier: Int) -> Int {
        levels.first { $0.levelIdentifier == identifier }?.bestStars ?? 0
    }

    func open(_ configuration: SugarWorkshopLevelConfiguration, state: SugarWorkshopLiveNavigationSession) {
        if SugarWorkshopProgressEngine.isLevelUnlocked(identifier: configuration.identifier, levels: levels) {
            notice = ""
            state.openLevel(configuration.identifier)
        } else if configuration.chapterIndex > 1 && SugarWorkshopProgressEngine.isLevelUnlocked(identifier: (configuration.chapterIndex - 1) * 10, levels: levels) == false && configuration.indexInChapter == 1 {
            notice = "Clear seven levels in the previous chapter."
        } else {
            notice = "Clear the previous level to open this one."
        }
    }
}

struct SugarWorkshopLevelMapScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopLevelMapPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Play", subtitle: SugarWorkshopChapterLibrary.title(for: presenter.chapter)) {
            SugarWorkshopLevelMapBody(presenter: presenter)
        }
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }
}

struct SugarWorkshopLevelMapBody: View {
    @ObservedObject var presenter: SugarWorkshopLevelMapPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.generous) {
            SugarWorkshopChoiceChips(
                options: Array(1...6),
                title: { SugarWorkshopChapterLibrary.title(for: $0) },
                isSelected: { $0 == presenter.chapter },
                onSelect: { presenter.chapter = $0 }
            )
            if SugarWorkshopChapterLibrary.artworkName(for: presenter.chapter).isEmpty == false {
                SugarWorkshopFittedCatalogImage(
                    assetCatalogName: SugarWorkshopChapterLibrary.artworkName(for: presenter.chapter),
                    height: 128,
                    contentMode: .fill
                )
                .clipShape(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous))
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            Text(SugarWorkshopChapterLibrary.blurb(for: presenter.chapter))
                .font(SugarWorkshopTypography.bodyReading())
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if presenter.notice.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.notice).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            ForEach(chapterLevels) { configuration in
                SugarWorkshopLevelCard(
                    configuration: configuration,
                    stars: presenter.stars(for: configuration.identifier),
                    unlocked: SugarWorkshopProgressEngine.isLevelUnlocked(identifier: configuration.identifier, levels: presenter.levels),
                    emphasized: configuration.identifier == SugarWorkshopProgressEngine.nextPlayableIdentifier(levels: presenter.levels)
                ) {
                    presenter.open(configuration, state: applicationState)
                }
            }
        }
        .padding(.top, SugarWorkshopSpacing.regular)
    }

    private var chapterLevels: [SugarWorkshopLevelConfiguration] {
        SugarWorkshopLevelCatalog.configurations.filter { $0.chapterIndex == presenter.chapter }
    }
}

struct SugarWorkshopLevelCard: View {
    let configuration: SugarWorkshopLevelConfiguration
    let stars: Int
    let unlocked: Bool
    let emphasized: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SugarWorkshopLevelCardFace(configuration: configuration, stars: stars, unlocked: unlocked)
                .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous).fill(unlocked ? SugarWorkshopSemanticColor.cardSurface : SugarWorkshopSemanticColor.lockedSurface))
                .modifier(SugarWorkshopOptionalLift(enabled: emphasized))
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
        .padding(.leading, configuration.indexInChapter.isMultiple(of: 2) ? 36 : SugarWorkshopSpacing.comfortable)
        .padding(.trailing, configuration.indexInChapter.isMultiple(of: 2) ? SugarWorkshopSpacing.comfortable : 36)
        .accessibilityLabel("Level \(configuration.identifier)")
    }
}

struct SugarWorkshopOptionalLift: ViewModifier {
    let enabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content.sugarWorkshopSoftLift()
        } else {
            content
        }
    }
}

struct SugarWorkshopLevelCardFace: View {
    let configuration: SugarWorkshopLevelConfiguration
    let stars: Int
    let unlocked: Bool

    var body: some View {
        HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
            Text("\(configuration.identifier)")
                .font(SugarWorkshopTypography.numeralStat())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .frame(width: 54)
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                Text(configuration.orders.first?.dessertName ?? configuration.chapterTitle)
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(configuration.boardLabel) · \(configuration.moveLimit) moves")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                SugarWorkshopStarReadout(stars: unlocked ? stars : 0)
            }
            Spacer(minLength: SugarWorkshopSpacing.compact)
            SugarWorkshopLevelIngredientCluster(kinds: Array(configuration.ingredientPool.prefix(3)), enabled: unlocked)
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .frame(maxWidth: .infinity, minHeight: SugarWorkshopSpacing.levelCardHeight, alignment: .leading)
    }
}

struct SugarWorkshopLevelIngredientCluster: View {
    let kinds: [SugarWorkshopKitchenIngredientIdentity]
    let enabled: Bool

    var body: some View {
        HStack(spacing: 2) {
            ForEach(kinds) { kind in
                SugarWorkshopAssetProvider.ingredientSlot(kind, width: 28, height: 28, isEnabled: enabled)
            }
        }
    }
}

struct SugarWorkshopStarReadout: View {
    let stars: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...3, id: \.self) { index in
                Text(index <= stars ? "★" : "☆")
                    .font(SugarWorkshopTypography.labelCompact())
                    .foregroundStyle(SugarWorkshopSemanticColor.accent)
            }
        }
        .accessibilityLabel("\(stars) stars")
    }
}
