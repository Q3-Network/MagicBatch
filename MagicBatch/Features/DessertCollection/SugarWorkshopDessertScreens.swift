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
            if filter == nil { filter = container.preferences.favoriteCategory }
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
        SugarWorkshopScreenScaffold(title: "Dessert Collection", subtitle: "Game formulas, not kitchen recipes", onBack: { applicationState.workshopPath.removeLast() }) {
            SugarWorkshopDessertAlbumBody(presenter: presenter)
        }
        .onAppear { presenter.reload(container) }
    }
}

struct SugarWorkshopDessertAlbumBody: View {
    @ObservedObject var presenter: SugarWorkshopDessertPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopChoiceChips(
                options: SugarWorkshopFictionalDessertCategory.allCases,
                title: { $0.title },
                isSelected: { $0 == presenter.filter },
                onSelect: { presenter.filter = $0 }
            )
            Text("These sequences belong to the puzzle. They are not cooking instructions.")
                .font(SugarWorkshopTypography.bodyReading())
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(presenter.visible) { dessert in
                    Button(action: { applicationState.workshopPath.append(.dessertDetail(dessert.identifier)) }) {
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
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous).fill(unlocked ? SugarWorkshopSemanticColor.cardSurface : SugarWorkshopSemanticColor.lockedSurface))
    }
}

struct SugarWorkshopCollectedDessertReadingScreen: View {
    let dessertIdentifier: String
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @State private var unlock: SugarWorkshopStoredDessertUnlockEntry?
    @State private var history: [SugarWorkshopStoredFulfilledOrderEntry] = []

    var body: some View {
        SugarWorkshopScreenScaffold(title: dessert?.name ?? "Dessert", subtitle: dessert?.category.title, onBack: { applicationState.workshopPath.removeLast() }) {
            detailBody
        }
        .onAppear { reload() }
    }

    private var detailBody: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            if let dessert {
                SugarWorkshopAssetSlot(assetCatalogName: dessert.assetCatalogName, emojiFallback: dessert.emojiFallback, width: 88, height: 88, isEnabled: unlock != nil)
                Text("Game formula. This is not a cooking recipe.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                Text(dessert.sequence.map(\.displayName).joined(separator: " then "))
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                Text("Completed \(unlock?.completionCount ?? 0) times.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                ForEach(history) { record in
                    Text(SugarWorkshopDateReading.short(record.createdAt))
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopSemanticColor.quietText)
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
