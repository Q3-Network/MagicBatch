import SwiftUI
import Combine

final class SugarWorkshopDessertPresenter: ObservableObject {
    @Published var unlocks: [SugarWorkshopStoredDessertUnlockEntry] = []
    @Published var history: [SugarWorkshopStoredFulfilledOrderEntry] = []
    @Published var filter: SugarWorkshopFictionalDessertCategory?
    @Published var failure = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            unlocks = try container.orders?.allDesserts() ?? []
            history = try container.orders?.allOrders() ?? []
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    var visible: [SugarWorkshopDessertDefinition] {
        SugarWorkshopLevelCatalog.desserts.filter { dessert in
            guard let filter else { return true }
            return dessert.category == filter
        }
    }

    func isUnlocked(_ identifier: String) -> Bool {
        unlocks.contains { $0.dessertIdentifier == identifier }
    }
}

struct SugarWorkshopDessertAlbumScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopDessertPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Dessert Collection", subtitle: "Win levels to unlock desserts", sceneAssetName: "Dessert Kingdom") {
            SugarWorkshopDessertAlbumBody(presenter: presenter)
        }
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }
}

struct SugarWorkshopDessertAlbumBody: View {
    @ObservedObject var presenter: SugarWorkshopDessertPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            Button(action: { presenter.filter = nil }) {
                SugarWorkshopCandyChip(title: "All desserts · \(presenter.unlocks.count) unlocked", isSelected: presenter.filter == nil, wash: SugarWorkshopColorPalette.vanilla, pearl: SugarWorkshopColorPalette.raspberry)
            }
            .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopChoiceChips(
                options: SugarWorkshopFictionalDessertCategory.allCases,
                title: { $0.title },
                isSelected: { $0 == presenter.filter },
                onSelect: { presenter.filter = $0 }
            )
            Text("Complete orders in levels to fill your collection. Tap a dessert to see where to find it.")
                .font(SugarWorkshopTypography.bodyReading())
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(presenter.visible) { dessert in
                    Button(action: { applicationState.collectionPath.append(.dessertDetail(dessert.identifier)) }) {
                        SugarWorkshopDessertTile(dessert: dessert, unlocked: presenter.isUnlocked(dessert.identifier))
                    }
                    .buttonStyle(SugarWorkshopCardPressButtonStyle())
                }
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        }
        .padding(.top, SugarWorkshopSpacing.regular)
    }
}

struct SugarWorkshopDessertTile: View {
    let dessert: SugarWorkshopDessertDefinition
    let unlocked: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            SugarWorkshopAssetSlot(assetCatalogName: dessert.assetCatalogName, emojiFallback: dessert.emojiFallback, width: 48, height: 48, isEnabled: unlocked)
                .frame(maxWidth: .infinity)
            Text(unlocked ? dessert.name : "Locked")
                .font(SugarWorkshopTypography.labelCompact())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text("Level \(dessert.levelIdentifier)")
                .font(SugarWorkshopTypography.captionQuiet())
                .foregroundStyle(SugarWorkshopSemanticColor.quietText)
        }
        .frame(maxWidth: .infinity, minHeight: SugarWorkshopSpacing.cardMinHeight, alignment: .leading)
        .padding(SugarWorkshopSpacing.regular)
        .sugarWorkshopRestAffordance(fill: unlocked ? SugarWorkshopSemanticColor.cardSurface : SugarWorkshopSemanticColor.lockedSurface)
    }
}

struct SugarWorkshopCollectedDessertReadingScreen: View {
    let dessertIdentifier: String
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @State private var unlock: SugarWorkshopStoredDessertUnlockEntry?
    @State private var history: [SugarWorkshopStoredFulfilledOrderEntry] = []

    var body: some View {
        SugarWorkshopScreenScaffold(title: unlock == nil ? "Mystery dessert" : (dessert?.name ?? "Dessert"), subtitle: dessert?.category.title, onBack: { if !applicationState.collectionPath.isEmpty { applicationState.collectionPath.removeLast() } }, sceneAssetName: "Dessert Kingdom") {
            detailBody
        }
        .onAppear { reload() }
    }

    private var detailBody: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            if let dessert {
                SugarWorkshopAssetSlot(assetCatalogName: dessert.assetCatalogName, emojiFallback: dessert.emojiFallback, width: 88, height: 88, isEnabled: unlock != nil)
                if let unlock {
                    Text("Unlocked in level \(dessert.levelIdentifier)")
                        .font(SugarWorkshopTypography.bodyReading())
                        .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                    Text(dessert.sequence.map(\.displayName).joined(separator: " → "))
                        .font(SugarWorkshopTypography.titleCard())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    Text("Completed \(unlock.completionCount) times")
                        .font(SugarWorkshopTypography.bodyReading())
                        .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                    SugarWorkshopPrimaryButton(title: "Replay level \(dessert.levelIdentifier)") {
                        applicationState.openLevel(dessert.levelIdentifier)
                    }
                } else {
                    Text("Complete the dessert order in level \(dessert.levelIdentifier) to unlock it.")
                        .font(SugarWorkshopTypography.bodyReading())
                        .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                    SugarWorkshopPrimaryButton(title: "Choose a level") {
                        applicationState.section = .play
                        applicationState.playPath = []
                    }
                }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
    }

    private var dessert: SugarWorkshopDessertDefinition? {
        SugarWorkshopLevelCatalog.desserts.first { $0.identifier == dessertIdentifier }
    }

    private func reload() {
        unlock = (try? container.orders?.allDesserts())?.first { $0.dessertIdentifier == dessertIdentifier }
        history = ((try? container.orders?.allOrders()) ?? []).filter { $0.dessertIdentifier == dessertIdentifier }
    }
}
