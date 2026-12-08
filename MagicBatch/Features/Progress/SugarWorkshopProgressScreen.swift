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

    var leadIngredient: (name: String, count: Int)? {
        guard let top = tallies.max(by: { $0.collectedCount < $1.collectedCount }), top.collectedCount > 0, let kind = SugarWorkshopKitchenIngredientIdentity(rawValue: top.ingredientRaw) else {
            return nil
        }
        return (kind.displayName, top.collectedCount)
    }

    func chapterIsOpen(_ chapter: Int) -> Bool {
        let start = (chapter - 1) * 10 + 1
        return SugarWorkshopProgressEngine.isLevelUnlocked(identifier: start, levels: levels)
    }

    func chapterIsCleared(_ chapter: Int) -> Bool {
        let start = (chapter - 1) * 10 + 1
        return (start..<(start + 10)).allSatisfy { identifier in
            (levels.first { $0.levelIdentifier == identifier }?.bestStars ?? 0) > 0
        }
    }

    func openChapter(_ chapter: Int, state: SugarWorkshopLiveNavigationSession) {
        let start = (chapter - 1) * 10 + 1
        let range = start..<(start + 10)
        if let next = range.first(where: { identifier in
            let stars = levels.first { $0.levelIdentifier == identifier }?.bestStars ?? 0
            return stars == 0 && SugarWorkshopProgressEngine.isLevelUnlocked(identifier: identifier, levels: levels)
        }) {
            state.openLevel(next)
            return
        }
        if let replay = range.first(where: { SugarWorkshopProgressEngine.isLevelUnlocked(identifier: $0, levels: levels) }) {
            state.openLevel(replay)
        }
    }
}

struct SugarWorkshopProgressScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopProgressPresenter()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Progress", subtitle: "Only what you have done", sceneAssetName: "Berry Orchard") {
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

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SugarWorkshopProgressLedger(presenter: presenter)
            SugarWorkshopProgressChapterPath(presenter: presenter, reduceMotion: reduceMotion, calm: calm)
                .padding(.top, SugarWorkshopSpacing.generous)
            SugarWorkshopProgressAchievementBanner(records: presenter.achievements)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
                .padding(.top, SugarWorkshopSpacing.generous)
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure)
                    .padding(.horizontal, SugarWorkshopSpacing.comfortable)
                    .padding(.top, SugarWorkshopSpacing.generous)
            }
        }
        .padding(.top, SugarWorkshopSpacing.compact)
    }
}

struct SugarWorkshopProgressLedger: View {
    @ObservedObject var presenter: SugarWorkshopProgressPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        let facts = presenter.facts
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            HStack(alignment: .center, spacing: SugarWorkshopSpacing.compact) {
                VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
                    Text("Collected stars")
                        .font(SugarWorkshopTypography.titleCard())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    HStack(alignment: .center, spacing: SugarWorkshopSpacing.compact) {
                        Text("\(facts.totalStars)")
                            .font(SugarWorkshopTypography.displayHero())
                            .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        SugarWorkshopAssetSlot(assetCatalogName: "SugarWorkshopStatStars", emojiFallback: "⭐", width: 28, height: 28)
                    }
                    Text("of 180 across six chapters")
                        .font(SugarWorkshopTypography.labelCompact())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                    if let average = facts.averageMoves {
                        Text(String(format: "Average %.1f moves", average))
                            .font(SugarWorkshopTypography.captionQuiet())
                            .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                SugarWorkshopFittedCatalogImage(assetCatalogName: "Progress", height: 108)
                    .frame(width: 96, height: 108)
                    .clipShape(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.imageWell, style: .continuous))
                    .padding(.trailing, -6)
            }
            HStack(spacing: SugarWorkshopSpacing.compact) {
                SugarWorkshopProgressFactChip(title: "\(facts.completedLevels) levels", index: 0)
                SugarWorkshopProgressFactChip(title: "\(facts.completedOrders) orders", index: 1)
                SugarWorkshopProgressFactChip(title: "Best \(facts.bestScore)", index: 2)
            }
            if facts.completedLevels == 0 {
                Button(action: { applicationState.openLevel(1) }) {
                    Text("Play the first level")
                        .font(SugarWorkshopTypography.buttonLabel())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Capsule().fill(SugarWorkshopColorPalette.frosting.opacity(0.92)))
                }
                .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
            }
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .background {
            SugarWorkshopPanelShape(radius: 38)
                .fill(
                    LinearGradient(
                        colors: [
                            SugarWorkshopColorPalette.goldenCaramel.opacity(0.96),
                            SugarWorkshopColorPalette.peach.opacity(0.9),
                            SugarWorkshopColorPalette.berryPink.opacity(0.82)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    SugarWorkshopPanelShape(radius: 38)
                        .stroke(Color.white.opacity(0.62), lineWidth: 1.5)
                }
                .sugarWorkshopSoftLift()
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopProgressFactChip: View {
    let title: String
    let index: Int

    var body: some View {
        SugarWorkshopCandyChip(
            title: title,
            wash: SugarWorkshopCandyChipInk.wash(at: index),
            pearl: SugarWorkshopCandyChipInk.pearl(at: index),
            fillsWidth: true
        )
    }
}

struct SugarWorkshopProgressChapterPath: View {
    @ObservedObject var presenter: SugarWorkshopProgressPresenter
    let reduceMotion: Bool
    let calm: Bool
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            HStack(alignment: .center, spacing: SugarWorkshopSpacing.compact) {
                VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                    Text("The map")
                        .font(SugarWorkshopTypography.titleCard())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    Text("Six chapters, thirty stars each.")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: { applicationState.openDesserts() }) {
                    SugarWorkshopCandyChip(
                        title: "\(presenter.facts.unlockedDesserts) desserts",
                        isSelected: true,
                        wash: SugarWorkshopColorPalette.berryPink,
                        pearl: SugarWorkshopColorPalette.raspberry
                    )
                }
                .buttonStyle(SugarWorkshopPrimarySectionTabPressStyle())
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            VStack(spacing: SugarWorkshopSpacing.regular) {
                ForEach(presenter.chapterBars) { bar in
                    SugarWorkshopProgressChapterPlate(
                        chapter: bar.id,
                        stars: bar.stars,
                        isOpen: presenter.chapterIsOpen(bar.id),
                        isCleared: presenter.chapterIsCleared(bar.id),
                        reduceMotion: reduceMotion,
                        calm: calm
                    ) {
                        presenter.openChapter(bar.id, state: applicationState)
                    }
                }
            }
        }
    }
}

struct SugarWorkshopProgressChapterPlate: View {
    let chapter: Int
    let stars: Int
    let isOpen: Bool
    let isCleared: Bool
    let reduceMotion: Bool
    let calm: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
                Text("\(chapter)")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(SugarWorkshopColorPalette.frosting.opacity(isOpen ? 0.92 : 0.55)))
                VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                    HStack(alignment: .firstTextBaseline, spacing: SugarWorkshopSpacing.compact) {
                        Text(SugarWorkshopChapterLibrary.title(for: chapter))
                            .font(SugarWorkshopTypography.titleCard())
                            .foregroundStyle(ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        if isCleared {
                            SugarWorkshopCandyChip(
                                title: "Cleared",
                                isSelected: true,
                                wash: SugarWorkshopColorPalette.vanilla,
                                pearl: SugarWorkshopColorPalette.cocoa,
                                density: .compact
                            )
                            .fixedSize()
                        }
                    }
                    Text(stars == 0 ? "No stars yet" : "\(stars) of 30")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(ink.opacity(0.72))
                    SugarWorkshopProgressMeter(fraction: CGFloat(stars) / 30, wash: meterWash, reduceMotion: reduceMotion, calm: calm)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(SugarWorkshopSpacing.comfortable)
            .background {
                SugarWorkshopPanelShape(radius: plateRadius)
                    .fill(
                        LinearGradient(
                            colors: [wash.opacity(isOpen ? 0.96 : 0.45), SugarWorkshopColorPalette.frosting.opacity(isOpen ? 0.55 : 0.35)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        SugarWorkshopPanelShape(radius: plateRadius)
                            .stroke(Color.white.opacity(isOpen ? 0.55 : 0.25), lineWidth: 1)
                    }
                    .sugarWorkshopSoftLift()
            }
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
        .disabled(isOpen == false)
        .padding(.leading, chapter.isMultiple(of: 2) ? 36 : SugarWorkshopSpacing.comfortable)
        .padding(.trailing, chapter.isMultiple(of: 2) ? SugarWorkshopSpacing.comfortable : 36)
        .accessibilityLabel("\(SugarWorkshopChapterLibrary.title(for: chapter)), \(stars) of 30 stars")
    }

    private var wash: Color {
        switch chapter {
        case 1: return SugarWorkshopColorPalette.peach
        case 2: return SugarWorkshopColorPalette.berryPink
        case 3: return SugarWorkshopColorPalette.goldenCaramel
        case 4: return SugarWorkshopColorPalette.raspberry.opacity(0.55)
        case 5: return SugarWorkshopColorPalette.iceBlue
        default: return SugarWorkshopColorPalette.vanilla
        }
    }

    private var meterWash: Color {
        switch chapter {
        case 1, 4: return SugarWorkshopColorPalette.raspberry
        case 2, 5: return SugarWorkshopColorPalette.blueberryBlue
        default: return SugarWorkshopColorPalette.cocoa
        }
    }

    private var ink: Color {
        SugarWorkshopColorPalette.cocoa
    }

    private var plateRadius: CGFloat {
        switch chapter {
        case 1: return 34
        case 2: return 22
        case 3: return 30
        case 4: return 18
        case 5: return 28
        default: return 36
        }
    }
}

struct SugarWorkshopProgressMeter: View {
    let fraction: CGFloat
    let wash: Color
    let reduceMotion: Bool
    let calm: Bool

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(SugarWorkshopColorPalette.frosting.opacity(0.72))
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(wash)
                        .frame(width: proxy.size.width * min(max(fraction, 0), 1))
                }
        }
        .frame(height: 8)
        .animation(SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.progressChange, reduceMotion: reduceMotion, calm: calm), value: fraction)
    }
}

struct SugarWorkshopProgressKitchen: View {
    @ObservedObject var presenter: SugarWorkshopProgressPresenter
    let reduceMotion: Bool
    let calm: Bool
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            Text("Kitchen record")
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            HStack(alignment: .top, spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopProgressBookPlate(presenter: presenter, reduceMotion: reduceMotion, calm: calm)
                VStack(spacing: SugarWorkshopSpacing.regular) {
                    SugarWorkshopProgressCountSlip(
                        title: "Favorites",
                        detail: presenter.facts.favoriteRecipes == 0 ? "None marked yet." : "Marked in the book.",
                        value: presenter.facts.favoriteRecipes,
                        wash: SugarWorkshopColorPalette.goldenCaramel,
                        radius: 20
                    ) {
                        applicationState.section = .recipes
                    }
                    SugarWorkshopProgressCountSlip(
                        title: "Pantry",
                        detail: presenter.facts.pantryCount == 0 ? "No jars recorded." : "Jars on the shelf.",
                        value: presenter.facts.pantryCount,
                        wash: SugarWorkshopColorPalette.peach,
                        radius: 24
                    ) {
                        applicationState.section = .pantry
                    }
                    SugarWorkshopProgressCountSlip(
                        title: "Shopping",
                        detail: presenter.facts.completedShoppingLists == 0 ? "No list finished." : "Lists you completed.",
                        value: presenter.facts.completedShoppingLists,
                        wash: SugarWorkshopColorPalette.iceBlue,
                        radius: 18
                    ) {
                        applicationState.openShopping()
                    }
                    SugarWorkshopProgressCountSlip(
                        title: "Collected",
                        detail: presenter.leadIngredient?.name ?? "Nothing yet.",
                        value: presenter.leadIngredient?.count ?? 0,
                        wash: SugarWorkshopColorPalette.softBlue,
                        radius: 28
                    ) {
                        applicationState.section = .play
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        }
    }
}

struct SugarWorkshopProgressBookPlate: View {
    @ObservedObject var presenter: SugarWorkshopProgressPresenter
    let reduceMotion: Bool
    let calm: Bool
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                HStack(alignment: .top, spacing: SugarWorkshopSpacing.compact) {
                    SugarWorkshopAssetSlot(assetCatalogName: "Recipes", emojiFallback: "📖", width: 36, height: 36)
                    Spacer(minLength: SugarWorkshopSpacing.tiny)
                    Text("\(presenter.facts.savedRecipes)")
                        .font(SugarWorkshopTypography.numeralStat())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                Text("Recipe book")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                if presenter.categoryBars.isEmpty {
                    Text("The book is blank. Save a recipe and the categories gather here.")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
                        ForEach(presenter.categoryBars) { bar in
                            SugarWorkshopProgressCategoryRow(bar: bar, peak: categoryPeak, wash: wash(for: bar.id), reduceMotion: reduceMotion, calm: calm)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(SugarWorkshopSpacing.comfortable)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                SugarWorkshopPanelShape(radius: 32)
                    .fill(
                        LinearGradient(
                            colors: [
                                SugarWorkshopColorPalette.vanilla.opacity(0.96),
                                SugarWorkshopColorPalette.cream.opacity(0.88)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .sugarWorkshopSoftLift()
            }
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
    }

    private func open() {
        if presenter.facts.savedRecipes == 0 {
            applicationState.activeSheet = .recipeEditor(nil)
        } else {
            applicationState.section = .recipes
        }
    }

    private var categoryPeak: Int {
        max(presenter.categoryBars.map(\.count).max() ?? 1, 1)
    }

    private func wash(for identifier: String) -> Color {
        let palette = [
            SugarWorkshopColorPalette.raspberry,
            SugarWorkshopColorPalette.blueberryBlue,
            SugarWorkshopColorPalette.cocoa,
            SugarWorkshopColorPalette.peach,
            SugarWorkshopColorPalette.goldenCaramel,
            SugarWorkshopColorPalette.softBlue,
            SugarWorkshopColorPalette.berryPink,
            SugarWorkshopColorPalette.raspberry
        ]
        let index = SugarWorkshopKitchenRecipeCategory.allCases.firstIndex { $0.rawValue == identifier } ?? 0
        return palette[index % palette.count]
    }
}

struct SugarWorkshopProgressCategoryRow: View {
    let bar: SugarWorkshopCategoryCountBar
    let peak: Int
    let wash: Color
    let reduceMotion: Bool
    let calm: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: SugarWorkshopSpacing.tiny) {
                Text(bar.label)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Spacer(minLength: SugarWorkshopSpacing.tiny)
                Text("\(bar.count)")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
            }
            SugarWorkshopProgressMeter(fraction: CGFloat(bar.count) / CGFloat(max(peak, 1)), wash: wash, reduceMotion: reduceMotion, calm: calm)
        }
    }
}

struct SugarWorkshopProgressCountSlip: View {
    let title: String
    let detail: String
    let value: Int
    let wash: Color
    let radius: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: SugarWorkshopSpacing.compact) {
                Text("\(value)")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(SugarWorkshopColorPalette.frosting.opacity(0.92)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(SugarWorkshopTypography.titleCard())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(detail)
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(SugarWorkshopSpacing.regular)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                SugarWorkshopPanelShape(radius: radius)
                    .fill(
                        LinearGradient(
                            colors: [wash.opacity(0.95), SugarWorkshopColorPalette.frosting.opacity(0.72)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .sugarWorkshopSoftLift()
            }
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
    }
}

struct SugarWorkshopProgressAchievementBanner: View {
    let records: [SugarWorkshopStoredAchievementUnlockEntry]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        Button(action: { applicationState.openAchievements() }) {
            HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopAssetSlot(assetCatalogName: "SugarWorkshopAchievementOpened", emojiFallback: "🧁", width: 44, height: 44)
                VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                    Text("Achievements")
                        .font(SugarWorkshopTypography.titleCard())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    Text(detail)
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(records.count)")
                    .font(SugarWorkshopTypography.numeralStat())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(SugarWorkshopSpacing.comfortable)
            .background {
                SugarWorkshopPanelShape(radius: 30)
                    .fill(
                        LinearGradient(
                            colors: [
                                SugarWorkshopColorPalette.berryPink.opacity(0.95),
                                SugarWorkshopColorPalette.frosting.opacity(0.8)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        SugarWorkshopPanelShape(radius: 30)
                            .stroke(Color.white.opacity(0.55), lineWidth: 1)
                    }
                    .sugarWorkshopSoftLift()
            }
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
    }

    private var detail: String {
        let definitions = SugarWorkshopAchievementCatalog.gameAchievements
        let earned = records.filter { record in definitions.contains { $0.identifier == record.achievementIdentifier } }.count
        return "\(earned) of \(definitions.count) earned."
    }
}

struct SugarWorkshopAchievementScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @State private var records: [SugarWorkshopStoredAchievementUnlockEntry] = []

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Achievements", subtitle: "Earned on this device", onBack: pop, sceneAssetName: "Berry Orchard") {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                ForEach(SugarWorkshopAchievementCatalog.gameAchievements) { definition in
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
        .sugarWorkshopRestAffordance(fill: record == nil ? SugarWorkshopSemanticColor.lockedSurface : SugarWorkshopSemanticColor.cardSurface)
    }
}

enum SugarWorkshopUpgradeWallet {
    static let maxRank = 3
    static func moveRank(_ ranks: Int) -> Int { min(max(ranks % 4, 0), maxRank) }
    static func starRank(_ ranks: Int) -> Int { min(max(ranks / 4, 0), maxRank) }
    static func moveCost(_ rank: Int) -> Int { (rank + 1) * 3 }
    static func starCost(_ rank: Int) -> Int { (rank + 1) * 5 }
    static func spent(_ ranks: Int) -> Int {
        (0..<moveRank(ranks)).reduce(0) { $0 + moveCost($1) }
        + (0..<starRank(ranks)).reduce(0) { $0 + starCost($1) }
    }
    static func available(stars: Int, ranks: Int) -> Int { max(0, stars - spent(ranks)) }
}

final class SugarWorkshopUpgradePresenter: ObservableObject {
    @Published var stars = 0
    @Published var ranks = 0
    @Published var hasSavedGame = false
    @Published var failure = ""

    var balance: Int { SugarWorkshopUpgradeWallet.available(stars: stars, ranks: ranks) }

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            stars = try container.levels?.all().reduce(0) { $0 + $1.bestStars } ?? 0
            ranks = container.preferences.upgradeRanks
            hasSavedGame = try container.matches?.load()?.status == .playing
            failure = ""
        } catch { failure = error.localizedDescription }
    }

    func buy(extraMoves: Bool, container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            guard let levels = container.levels else { return }
            let total = try levels.all().reduce(0) { $0 + $1.bestStars }
            let current = container.preferences.upgradeRanks
            let rank = extraMoves ? SugarWorkshopUpgradeWallet.moveRank(current) : SugarWorkshopUpgradeWallet.starRank(current)
            let cost = extraMoves ? SugarWorkshopUpgradeWallet.moveCost(rank) : SugarWorkshopUpgradeWallet.starCost(rank)
            guard rank < SugarWorkshopUpgradeWallet.maxRank,
                  SugarWorkshopUpgradeWallet.available(stars: total, ranks: current) >= cost else { return }
            container.preferences.upgradeRanks = current + (extraMoves ? 1 : 4)
            container.applicationState.bump()
            reload(container)
        } catch { failure = error.localizedDescription }
    }
}

struct SugarWorkshopUpgradeScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopUpgradePresenter()

    var body: some View {
        SugarWorkshopFadedScroll {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                HStack {
                    Button(action: { applicationState.section = .workshop }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(SugarWorkshopColorPalette.vanilla))
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    }
                    .accessibilityLabel("Back")
                    Spacer()
                    HStack(spacing: 5) {
                        SugarWorkshopAssetSlot(assetCatalogName: "SugarWorkshopStatStars", emojiFallback: "⭐", width: 28, height: 28)
                        Text("\(presenter.balance)").font(SugarWorkshopTypography.numeralStat())
                        Text("AVAILABLE").font(SugarWorkshopTypography.captionQuiet())
                    }
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .padding(.horizontal, SugarWorkshopSpacing.regular)
                    .background(Capsule().fill(SugarWorkshopColorPalette.vanilla))
                }
                hero
                VStack(alignment: .leading, spacing: 4) {
                    Text("HOW TO EARN STARS")
                        .font(SugarWorkshopTypography.labelCompact())
                    Text("Complete levels to earn up to 3 stars. Replay a level to improve your best result and earn the difference. Spend available stars on permanent upgrades; score is separate.")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Earned: \(presenter.stars)  ·  Spent: \(SugarWorkshopUpgradeWallet.spent(presenter.ranks))  ·  Available: \(presenter.balance)")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                .padding(SugarWorkshopSpacing.regular)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 20).fill(SugarWorkshopColorPalette.vanilla.opacity(0.95)))
                if presenter.hasSavedGame {
                    Text("Upgrades apply to your next new or replayed level.")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .padding(SugarWorkshopSpacing.compact)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 16).fill(SugarWorkshopColorPalette.vanilla.opacity(0.94)))
                }
                upgradeCard(title: "Extra moves", detail: "+1 move in every new game", asset: "Lollipop", rank: SugarWorkshopUpgradeWallet.moveRank(presenter.ranks), cost: SugarWorkshopUpgradeWallet.moveCost(SugarWorkshopUpgradeWallet.moveRank(presenter.ranks)), extraMoves: true, color: SugarWorkshopColorPalette.berryPink)
                upgradeCard(title: "Star boost", detail: "+1 move allowed for earning 2 or 3 stars per rank", asset: "Recipe Collection", rank: SugarWorkshopUpgradeWallet.starRank(presenter.ranks), cost: SugarWorkshopUpgradeWallet.starCost(SugarWorkshopUpgradeWallet.starRank(presenter.ranks)), extraMoves: false, color: SugarWorkshopColorPalette.softBlue)
                if !presenter.failure.isEmpty { SugarWorkshopFailureBanner(message: presenter.failure) }
                SugarWorkshopSecondaryButton(title: "Play levels") { applicationState.section = .play; applicationState.playPath = [] }
            }
            .padding(SugarWorkshopSpacing.comfortable)
        }
        .background { SugarWorkshopSceneBackground(assetCatalogName: "Dessert Kingdom", softensDetail: false) }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("POWER UP!")
                .font(SugarWorkshopTypography.titleSection())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("Turn your level stars into permanent boosts.")
                .font(SugarWorkshopTypography.bodyReading())
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
        .padding(SugarWorkshopSpacing.comfortable)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [SugarWorkshopColorPalette.berryPink, SugarWorkshopColorPalette.vanilla], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.white.opacity(0.85), lineWidth: 3))
                .sugarWorkshopSoftLift()
        }
    }

    private func upgradeCard(title: String, detail: String, asset: String, rank: Int, cost: Int, extraMoves: Bool, color: Color) -> some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            HStack(spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopFittedCatalogImage(assetCatalogName: asset, height: 70)
                    .frame(width: 70, height: 70)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(SugarWorkshopTypography.titleCard())
                    Text(detail).font(SugarWorkshopTypography.captionQuiet()).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 4) {
                        ForEach(0..<SugarWorkshopUpgradeWallet.maxRank, id: \.self) { index in
                            Image(systemName: index < rank ? "star.fill" : "star")
                                .font(.system(size: 13, weight: .bold))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(SugarWorkshopColorPalette.cocoa)
            SugarWorkshopPrimaryButton(title: rank == SugarWorkshopUpgradeWallet.maxRank ? "MAX LEVEL" : "UPGRADE · \(cost) STARS", isEnabled: rank < SugarWorkshopUpgradeWallet.maxRank && presenter.balance >= cost) {
                presenter.buy(extraMoves: extraMoves, container: container)
            }
            if rank < SugarWorkshopUpgradeWallet.maxRank && presenter.balance < cost {
                Text("Need \(cost - presenter.balance) more stars")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(SugarWorkshopSpacing.regular)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [color, SugarWorkshopColorPalette.vanilla], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.white.opacity(0.85), lineWidth: 3))
                .sugarWorkshopSoftLift()
        }
    }
}
