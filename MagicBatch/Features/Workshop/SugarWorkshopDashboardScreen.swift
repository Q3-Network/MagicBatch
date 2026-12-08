import SwiftUI
import Combine

final class SugarWorkshopWorkshopPresenter: ObservableObject {
    @Published var levels: [SugarWorkshopStoredLevelProgressEntry] = []
    @Published var orders: [SugarWorkshopStoredFulfilledOrderEntry] = []
    @Published var desserts: [SugarWorkshopStoredDessertUnlockEntry] = []
    @Published var recipes: [SugarWorkshopStoredKitchenRecipeDocument] = []
    @Published var pantry: [SugarWorkshopStoredPantryIngredientEntry] = []
    @Published var lists: [SugarWorkshopStoredShoppingListDocument] = []
    @Published var achievements: [SugarWorkshopStoredAchievementUnlockEntry] = []
    @Published var snapshot: SugarWorkshopGameSnapshot?
    @Published var failure = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            levels = try container.levels?.all() ?? []
            orders = try container.orders?.allOrders() ?? []
            desserts = try container.orders?.allDesserts() ?? []
            recipes = try container.recipes?.all() ?? []
            pantry = try container.pantry?.all() ?? []
            lists = try container.shopping?.all() ?? []
            achievements = try container.achievements?.all() ?? []
            snapshot = try container.matches?.load()
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    var chapterTitle: String {
        let next = SugarWorkshopProgressEngine.nextPlayableIdentifier(levels: levels)
        return SugarWorkshopLevelCatalog.configuration(for: next)?.chapterTitle ?? "Fruit Garden"
    }

    var stars: Int { levels.reduce(0) { $0 + $1.bestStars } }
    var lowStock: Int { pantry.filter(\.isLowStock).count }
    var openShoppingCount: Int {
        lists.first(where: { $0.isCompleted == false })?.items.filter { $0.isPurchased == false }.count ?? 0
    }

    func continuePlay(_ container: SugarWorkshopRuntimeDependencyGraph) {
        if let snapshot, snapshot.status == .playing {
            container.applicationState.openLevel(snapshot.levelIdentifier)
            return
        }
        container.applicationState.openLevel(SugarWorkshopProgressEngine.nextPlayableIdentifier(levels: levels))
    }
}

struct SugarWorkshopDashboardScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopWorkshopPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: applicationState.workshopName, subtitle: presenter.chapterTitle) {
            SugarWorkshopDashboardBody(presenter: presenter)
        }
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }
}

struct SugarWorkshopDashboardBody: View {
    @ObservedObject var presenter: SugarWorkshopWorkshopPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.generous) {
            SugarWorkshopFittedCatalogImage(assetCatalogName: "Dessert Workshop", height: 120)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopDashboardActions(presenter: presenter)
            SugarWorkshopStatMosaic(presenter: presenter)
            SugarWorkshopRecipeStrip(recipes: Array(presenter.recipes.prefix(4)))
            SugarWorkshopPantryStrip(items: presenter.pantry)
            SugarWorkshopShoppingStrip(count: presenter.openShoppingCount)
            SugarWorkshopAchievementStrip(records: presenter.achievements)
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
        }
        .padding(.top, SugarWorkshopSpacing.regular)
    }
}

struct SugarWorkshopDashboardActions: View {
    @ObservedObject var presenter: SugarWorkshopWorkshopPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(spacing: SugarWorkshopSpacing.regular) {
            HStack {
                Text(resumeTitle)
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                Spacer()
                Button(action: { applicationState.activeSheet = .settings }) {
                    Text("Settings")
                        .font(SugarWorkshopTypography.labelCompact())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                        .padding(.horizontal, SugarWorkshopSpacing.regular)
                        .frame(height: 36)
                        .sugarWorkshopRestAffordance(fill: SugarWorkshopSemanticColor.raisedSurface, radius: SugarWorkshopCornerRadius.chip)
                }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            }
            SugarWorkshopPrimaryButton(title: "Continue Playing") { presenter.continuePlay(container) }
            HStack(spacing: SugarWorkshopSpacing.compact) {
                SugarWorkshopSecondaryButton(title: "New recipe") { applicationState.activeSheet = .recipeEditor(nil) }
                SugarWorkshopSecondaryButton(title: "Scale") { applicationState.openPortion(recipe: nil) }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }

    private var resumeTitle: String {
        if presenter.snapshot?.status == .playing { return "A batch is still on the board." }
        return "You lean toward \(applicationState.favoriteCategory.title)."
    }
}

struct SugarWorkshopStatMosaic: View {
    @ObservedObject var presenter: SugarWorkshopWorkshopPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(spacing: SugarWorkshopSpacing.regular) {
            HStack(spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopStatTile(title: "Stars", value: "\(presenter.stars)", emoji: "⭐", asset: "SugarWorkshopStatStars")
                SugarWorkshopStatTile(title: "Orders", value: "\(presenter.orders.count)", emoji: "🍩", asset: "SugarWorkshopStatOrders")
            }
            HStack(spacing: SugarWorkshopSpacing.regular) {
                Button(action: { applicationState.openDesserts() }) {
                    SugarWorkshopStatTile(title: "Desserts", value: "\(presenter.desserts.count)", emoji: "🍰", asset: "SugarWorkshopStatDesserts")
                }
                .buttonStyle(SugarWorkshopCardPressButtonStyle())
                SugarWorkshopStatTile(title: "Low stock", value: "\(presenter.lowStock)", emoji: "🧺", asset: "SugarWorkshopStatPantry")
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopStatTile: View {
    let title: String
    let value: String
    let emoji: String
    let asset: String

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            SugarWorkshopAssetSlot(assetCatalogName: asset, emojiFallback: emoji, width: 32, height: 32)
            Text(value).font(SugarWorkshopTypography.numeralStat()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Text(title).font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
        }
        .frame(maxWidth: .infinity, minHeight: SugarWorkshopSpacing.statTileHeight, alignment: .leading)
        .padding(SugarWorkshopSpacing.comfortable)
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous).fill(SugarWorkshopSemanticColor.cardSurface))
    }
}

struct SugarWorkshopRecipeStrip: View {
    let recipes: [SugarWorkshopStoredKitchenRecipeDocument]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("Recent recipes").font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if recipes.isEmpty {
                SugarWorkshopInlineEmpty(emoji: "📖", asset: "SugarWorkshopEmptyRecipes", title: "No personal recipes yet", message: "Write the first one in your own words.", actionTitle: "Create a recipe") {
                    applicationState.activeSheet = .recipeEditor(nil)
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: SugarWorkshopSpacing.regular) {
                        Color.clear.frame(width: SugarWorkshopSpacing.comfortable)
                        ForEach(recipes) { recipe in
                            Button(action: { applicationState.openRecipe(recipe.id) }) {
                                SugarWorkshopRecipeMiniCard(recipe: recipe)
                            }
                            .buttonStyle(SugarWorkshopCardPressButtonStyle())
                        }
                        Color.clear.frame(width: SugarWorkshopSpacing.comfortable)
                    }
                }
            }
        }
    }
}

struct SugarWorkshopRecipeMiniCard: View {
    let recipe: SugarWorkshopStoredKitchenRecipeDocument

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text(recipe.category.title).font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            Text(recipe.name).font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText).fixedSize(horizontal: false, vertical: true)
            Text("\(recipe.servingCount) servings").font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.quietText)
        }
        .frame(width: 180, height: SugarWorkshopSpacing.cardMinHeight, alignment: .leading)
        .padding(SugarWorkshopSpacing.comfortable)
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous).fill(SugarWorkshopSemanticColor.raisedSurface))
    }
}

struct SugarWorkshopPantryStrip: View {
    let items: [SugarWorkshopStoredPantryIngredientEntry]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("Pantry").font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            if items.isEmpty {
                SugarWorkshopInlineEmpty(emoji: "🧺", asset: "SugarWorkshopEmptyPantry", title: "The pantry is empty", message: "Record what you already have on hand.", actionTitle: "Add ingredient") {
                    applicationState.activeSheet = .pantryEditor(nil)
                }
            } else {
                Text("\(items.count) ingredients recorded. \(items.filter(\.isLowStock).count) at or below the threshold you set.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                SugarWorkshopSecondaryButton(title: "Open pantry") { applicationState.section = .pantry }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopShoppingStrip: View {
    let count: Int
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("Shopping").font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            if count == 0 {
                SugarWorkshopInlineEmpty(emoji: "🛒", asset: "SugarWorkshopEmptyShopping", title: "Nothing to buy", message: "Build a list from a recipe or add a line yourself.", actionTitle: "Open shopping list") {
                    applicationState.openShopping()
                }
            } else {
                Text("\(count) items still to buy.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                SugarWorkshopSecondaryButton(title: "Review list") { applicationState.openShopping() }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopAchievementStrip: View {
    let records: [SugarWorkshopStoredAchievementUnlockEntry]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("Achievements").font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            if records.isEmpty {
                SugarWorkshopInlineEmpty(emoji: "🌟", asset: "SugarWorkshopEmptyAchievements", title: "No achievements yet", message: "Clear a level or save a recipe to earn the first one.", actionTitle: "Play the first level") {
                    applicationState.openLevel(1)
                }
            } else {
                Text(latestTitle)
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                SugarWorkshopSecondaryButton(title: "See achievements") { applicationState.openAchievements() }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }

    private var latestTitle: String {
        let latest = records.max(by: { $0.createdAt < $1.createdAt })
        let match = SugarWorkshopAchievementCatalog.all.first { $0.identifier == latest?.achievementIdentifier }
        return "\(records.count) earned. Latest: \(match?.title ?? "Workshop")."
    }
}

struct SugarWorkshopInlineEmpty: View {
    let emoji: String
    let asset: String
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            HStack(alignment: .top, spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopEmptyIconWell(assetCatalogName: asset, emoji: emoji)
                VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                    SugarWorkshopEmptyTitleText(text: title).multilineTextAlignment(.leading)
                    SugarWorkshopEmptyMessageText(text: message).multilineTextAlignment(.leading)
                }
            }
            Button(action: action) {
                Text(actionTitle)
                    .font(SugarWorkshopTypography.buttonLabel())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .frame(height: SugarWorkshopSpacing.buttonHeight)
                    .background(
                        SugarWorkshopCatalogPlate(
                            assetCatalogName: "Primary Button",
                            fallback: SugarWorkshopSemanticColor.accent,
                            topFraction: 0.26,
                            bottomFraction: 0.16,
                            sideFraction: 0.18
                        )
                    )
            }
            .buttonStyle(SugarWorkshopEmptyCallPressStyle())
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous).fill(SugarWorkshopSemanticColor.cardSurface))
    }
}
