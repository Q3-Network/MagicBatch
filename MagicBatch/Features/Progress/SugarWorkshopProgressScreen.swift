import Charts
import SwiftUI
import Combine

struct SugarWorkshopChapterStarBar: Identifiable {
    var id: Int
    var label: String
    var stars: Int
}

struct SugarWorkshopCategoryCountBar: Identifiable {
    var id: String
    var label: String
    var count: Int
}

final class SugarWorkshopProgressPresenter: ObservableObject {
    @Published var levels: [SugarWorkshopStoredLevelProgressEntry] = []
    @Published var orders: [SugarWorkshopStoredFulfilledOrderEntry] = []
    @Published var desserts: [SugarWorkshopStoredDessertUnlockEntry] = []
    @Published var recipes: [SugarWorkshopStoredKitchenRecipeDocument] = []
    @Published var pantry: [SugarWorkshopStoredPantryIngredientEntry] = []
    @Published var lists: [SugarWorkshopStoredShoppingListDocument] = []
    @Published var tallies: [SugarWorkshopStoredIngredientCollectionTally] = []
    @Published var achievements: [SugarWorkshopStoredAchievementUnlockEntry] = []
    @Published var generousMoveWin = false
    @Published var failure = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            levels = try container.levels?.all() ?? []
            orders = try container.orders?.allOrders() ?? []
            desserts = try container.orders?.allDesserts() ?? []
            recipes = try container.recipes?.all() ?? []
            pantry = try container.pantry?.all() ?? []
            lists = try container.shopping?.all() ?? []
            tallies = try container.tallies?.all() ?? []
            achievements = try container.achievements?.all() ?? []
            generousMoveWin = container.preferences.generousMoveWin
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    var facts: SugarWorkshopProgressFacts {
        SugarWorkshopProgressEngine.facts(levels: levels, orders: orders, desserts: desserts, recipes: recipes, pantry: pantry, lists: lists, generousMoveWin: generousMoveWin)
    }

    var chapterBars: [SugarWorkshopChapterStarBar] {
        (1...6).map { chapter in
            let start = (chapter - 1) * 10 + 1
            let stars = (start..<(start + 10)).reduce(0) { partial, identifier in
                partial + (levels.first { $0.levelIdentifier == identifier }?.bestStars ?? 0)
            }
            return SugarWorkshopChapterStarBar(id: chapter, label: "\(chapter)", stars: stars)
        }
    }

    var categoryBars: [SugarWorkshopCategoryCountBar] {
        SugarWorkshopKitchenRecipeCategory.allCases.map { category in
            SugarWorkshopCategoryCountBar(id: category.rawValue, label: category.title, count: recipes.filter { $0.category == category }.count)
        }.filter { $0.count > 0 }
    }

    var topIngredient: String {
        guard let top = tallies.max(by: { $0.collectedCount < $1.collectedCount }), let kind = SugarWorkshopKitchenIngredientIdentity(rawValue: top.ingredientRaw) else {
            return "No ingredients collected yet."
        }
        return "\(kind.displayName) \(top.collectedCount)"
    }
}

struct SugarWorkshopProgressScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopProgressPresenter()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Progress", subtitle: "Only what you have done") {
            SugarWorkshopProgressBody(presenter: presenter, reduceMotion: reduceMotion, calm: calmAnimation)
        }
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }
}

struct SugarWorkshopProgressBody: View {
    @ObservedObject var presenter: SugarWorkshopProgressPresenter
    let reduceMotion: Bool
    let calm: Bool
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.generous) {
            SugarWorkshopProgressMosaic(presenter: presenter)
            SugarWorkshopStarChart(bars: presenter.chapterBars, hasProgress: presenter.facts.completedLevels > 0, reduceMotion: reduceMotion, calm: calm)
            SugarWorkshopRecipeChart(bars: presenter.categoryBars, reduceMotion: reduceMotion, calm: calm)
            SugarWorkshopProgressReading(facts: presenter.facts, topIngredient: presenter.topIngredient)
            SugarWorkshopSecondaryButton(title: "Achievements") { applicationState.progressPath.append(.achievementWall) }
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
        }
        .padding(.top, SugarWorkshopSpacing.regular)
    }
}

struct SugarWorkshopProgressMosaic: View {
    @ObservedObject var presenter: SugarWorkshopProgressPresenter

    var body: some View {
        let facts = presenter.facts
        VStack(spacing: SugarWorkshopSpacing.regular) {
            HStack(spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopStatTile(title: "Levels", value: "\(facts.completedLevels)", emoji: "🎯", asset: "SugarWorkshopStatLevels")
                SugarWorkshopStatTile(title: "Stars", value: "\(facts.totalStars)", emoji: "⭐", asset: "SugarWorkshopStatStars")
            }
            HStack(spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopStatTile(title: "Orders", value: "\(facts.completedOrders)", emoji: "🍩", asset: "SugarWorkshopStatOrders")
                SugarWorkshopStatTile(title: "Desserts", value: "\(facts.unlockedDesserts)", emoji: "🍰", asset: "SugarWorkshopStatDesserts")
            }
            HStack(spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopStatTile(title: "Best score", value: "\(facts.bestScore)", emoji: "🏆", asset: "SugarWorkshopStatBest")
                SugarWorkshopStatTile(title: "Chapters", value: "\(facts.chapterClears) of 6", emoji: "🗺️", asset: "SugarWorkshopStatChapters")
            }
            HStack(spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopStatTile(title: "Recipes", value: "\(facts.savedRecipes)", emoji: "📖", asset: "SugarWorkshopStatRecipes")
                SugarWorkshopStatTile(title: "Favorites", value: "\(facts.favoriteRecipes)", emoji: "💛", asset: "SugarWorkshopStatFavorites")
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopProgressReading: View {
    let facts: SugarWorkshopProgressFacts
    let topIngredient: String

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text(averageLine).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            Text(topIngredient).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            Text("Pantry records \(facts.pantryCount). Finished shopping lists \(facts.completedShoppingLists).")
                .font(SugarWorkshopTypography.bodyReading())
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }

    private var averageLine: String {
        guard let average = facts.averageMoves else { return "Average moves appear after a completed level." }
        return String(format: "Average moves %.1f", average)
    }
}

struct SugarWorkshopStarChart: View {
    let bars: [SugarWorkshopChapterStarBar]
    let hasProgress: Bool
    let reduceMotion: Bool
    let calm: Bool
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("Stars by chapter").font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            if hasProgress {
                Chart(bars) { bar in
                    BarMark(x: .value("Chapter", bar.label), y: .value("Stars", bar.stars))
                        .foregroundStyle(SugarWorkshopSemanticColor.chartBar)
                }
                .frame(height: 180)
                .animation(SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.progressChange, reduceMotion: reduceMotion, calm: calm), value: bars.map(\.stars))
            } else {
                SugarWorkshopInlineEmpty(emoji: "🌟", asset: "SugarWorkshopEmptyProgress", title: "No levels cleared", message: "Stars appear here after you win a level.", actionTitle: "Play the first level") {
                    applicationState.openLevel(1)
                }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopRecipeChart: View {
    let bars: [SugarWorkshopCategoryCountBar]
    let reduceMotion: Bool
    let calm: Bool
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("Recipe categories").font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            if bars.isEmpty {
                SugarWorkshopInlineEmpty(emoji: "📖", asset: "SugarWorkshopEmptyRecipeChart", title: "No saved recipes", message: "Category counts appear after you save a recipe.", actionTitle: "Write a recipe") {
                    applicationState.activeSheet = .recipeEditor(nil)
                }
            } else {
                Chart(bars) { bar in
                    BarMark(x: .value("Category", bar.label), y: .value("Recipes", bar.count))
                        .foregroundStyle(SugarWorkshopSemanticColor.chartSecondary)
                }
                .frame(height: 200)
                .animation(SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.progressChange, reduceMotion: reduceMotion, calm: calm), value: bars.map(\.count))
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopAchievementScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @State private var records: [SugarWorkshopStoredAchievementUnlockEntry] = []

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Achievements", subtitle: "Earned on this device", onBack: pop) {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                ForEach(SugarWorkshopAchievementCatalog.all) { definition in
                    SugarWorkshopAchievementRow(definition: definition, record: records.first { $0.achievementIdentifier == definition.identifier })
                }
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            .padding(.top, SugarWorkshopSpacing.regular)
        }
        .onAppear { records = (try? container.achievements?.all()) ?? [] }
    }

    private func pop() {
        if applicationState.progressPath.isEmpty == false {
            applicationState.progressPath.removeLast()
        } else if applicationState.workshopPath.isEmpty == false {
            applicationState.workshopPath.removeLast()
        }
    }
}

struct SugarWorkshopAchievementRow: View {
    let definition: SugarWorkshopAchievementDefinition
    let record: SugarWorkshopStoredAchievementUnlockEntry?

    var body: some View {
        HStack(alignment: .top, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopAssetSlot(assetCatalogName: definition.assetCatalogName, emojiFallback: definition.emojiFallback, width: 40, height: 40, isEnabled: record != nil)
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                Text(definition.title).font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                Text(definition.detail).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                Text(record == nil ? "Still locked" : "Earned \(SugarWorkshopDateReading.short(record?.createdAt))")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.quietText)
            }
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .frame(maxWidth: .infinity, minHeight: SugarWorkshopSpacing.cardMinHeight, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous).fill(record == nil ? SugarWorkshopSemanticColor.lockedSurface : SugarWorkshopSemanticColor.cardSurface))
    }
}
