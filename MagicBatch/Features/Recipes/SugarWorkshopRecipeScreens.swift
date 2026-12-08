import SwiftUI
import Combine

final class SugarWorkshopRecipeListPresenter: ObservableObject {
    @Published var recipes: [SugarWorkshopStoredKitchenRecipeDocument] = []
    @Published var pantry: [SugarWorkshopStoredPantryIngredientEntry] = []
    @Published var query = ""
    @Published var category: SugarWorkshopKitchenRecipeCategory?
    @Published var favoritesOnly = false
    @Published var failure = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            recipes = try container.recipes?.all() ?? []
            pantry = try container.pantry?.all() ?? []
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    func saveExample(_ example: SugarWorkshopExampleRecipe, container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            guard let repository = container.recipes else { return }
            if let existing = recipes.first(where: { $0.name == example.name }) {
                container.applicationState.openRecipe(existing.id)
                return
            }
            let now = Date()
            let recipe = SugarWorkshopStoredKitchenRecipeDocument(
                id: UUID(), name: example.name, category: .fruitDesserts, servingCount: 2,
                preparationMinutes: 10, cookingMinutes: 0, notes: "", isFavorite: false,
                photoFileName: "", createdAt: now, updatedAt: now,
                ingredients: example.ingredients.enumerated().map { index, item in
                    SugarWorkshopStoredRecipeIngredientLine(id: UUID(), name: item.0, quantity: item.1, unit: item.2, sortIndex: index)
                },
                steps: example.steps.enumerated().map { index, text in
                    SugarWorkshopStoredPreparationStepLine(id: UUID(), text: text, sortIndex: index)
                }
            )
            try repository.save(recipe)
            container.applicationState.bump()
            container.applicationState.openRecipe(recipe.id)
        } catch { failure = error.localizedDescription }
    }

    var visible: [SugarWorkshopStoredKitchenRecipeDocument] {
        recipes.filter { recipe in
            let matchesQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || recipe.name.localizedCaseInsensitiveContains(query)
            let matchesCategory = category == nil || recipe.category == category
            let matchesFavorite = favoritesOnly == false || recipe.isFavorite
            return matchesQuery && matchesCategory && matchesFavorite
        }
    }

    func grouped() -> [(String, [SugarWorkshopStoredKitchenRecipeDocument])] {
        SugarWorkshopKitchenRecipeCategory.allCases.compactMap { category in
            let values = visible.filter { $0.category == category }
            guard values.isEmpty == false else { return nil }
            return (category.title, values)
        }
    }
}

struct SugarWorkshopExampleRecipe: Identifiable {
    let name: String
    let ingredients: [(String, Double, SugarWorkshopMeasurementUnit)]
    let steps: [String]
    var id: String { name }

    static let all: [SugarWorkshopExampleRecipe] = [
        .init(name: "Strawberry yogurt cups", ingredients: [("Strawberries", 200, .grams), ("Yogurt", 200, .grams), ("Honey", 2, .teaspoons)], steps: ["Wash and slice the strawberries.", "Spoon yogurt into two cups, add berries and drizzle with honey."]),
        .init(name: "Banana berry bowl", ingredients: [("Banana", 1, .pieces), ("Blueberries", 100, .grams), ("Yogurt", 200, .grams)], steps: ["Slice the banana and rinse the blueberries.", "Divide the yogurt between bowls and top with fruit."])
    ]
}

struct SugarWorkshopRecipeListScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopRecipeListPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Recipes", subtitle: "Save what you want to make", sceneAssetName: "Dessert Kingdom") {
            SugarWorkshopRecipeListBody(presenter: presenter)
        }
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }
}

struct SugarWorkshopRecipeListBody: View {
    @ObservedObject var presenter: SugarWorkshopRecipeListPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                Text("Plan something delicious")
                    .font(SugarWorkshopTypography.titleCard())
                Text("Save a recipe, see which ingredients you already have, then shop for the rest.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                SugarWorkshopPrimaryButton(title: "Add my recipe") { applicationState.activeSheet = .recipeEditor(nil) }
                SugarWorkshopSecondaryButton(title: "Check my pantry") { applicationState.section = .pantry }
            }
            .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            .padding(SugarWorkshopSpacing.regular)
            .sugarWorkshopRestAffordance(fill: SugarWorkshopColorPalette.berryPink)
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if presenter.recipes.isEmpty == false {
                SugarWorkshopTextWell(title: "Search recipes", text: $presenter.query)
                    .padding(.horizontal, SugarWorkshopSpacing.comfortable)
                SugarWorkshopChoiceChips(options: SugarWorkshopKitchenRecipeCategory.allCases, title: { $0.title }, isSelected: { $0 == presenter.category }, onSelect: { presenter.category = presenter.category == $0 ? nil : $0 })
            }
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure)
                    .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            recipeContent
        }
        .padding(.top, SugarWorkshopSpacing.compact)
    }

    @ViewBuilder
    private var recipeContent: some View {
        if presenter.recipes.isEmpty {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                Text("Try a recipe")
                    .font(SugarWorkshopTypography.titleCard())
                Text("Choose an example to save it to your book and check its ingredients.")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                ForEach(SugarWorkshopExampleRecipe.all) { example in
                    Button(action: { presenter.saveExample(example, container: container) }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(example.name).font(SugarWorkshopTypography.labelCompact())
                                Text("\(example.ingredients.count) ingredients · 10 min").font(SugarWorkshopTypography.captionQuiet())
                            }
                            Spacer()
                            Text("Save & open  ›").font(SugarWorkshopTypography.labelCompact())
                        }
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                        .padding(SugarWorkshopSpacing.regular)
                        .sugarWorkshopRestAffordance(fill: SugarWorkshopColorPalette.vanilla)
                    }
                    .buttonStyle(SugarWorkshopCardPressButtonStyle())
                }
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        } else if presenter.visible.isEmpty {
            SugarWorkshopRecipeFilterMiss {
                presenter.query = ""
                presenter.category = nil
                presenter.favoritesOnly = false
            }
        } else {
            ForEach(presenter.grouped(), id: \.0) { band, recipes in
                SugarWorkshopRecipeBand(title: band, recipes: recipes)
            }
        }
    }
}

struct SugarWorkshopRecipeBookHeader: View {
    let count: Int
    let favoriteCount: Int
    let favoritesOnly: Bool
    let onNew: () -> Void
    let onPortions: () -> Void
    let onFavorites: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopFittedCatalogImage(assetCatalogName: "Recipe Collection", height: 84)
                .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
                Text(count == 0 ? "The book is empty" : "\(count) saved")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: SugarWorkshopSpacing.compact) {
                    SugarWorkshopRecipeCompactAction(title: "New", wash: SugarWorkshopColorPalette.goldenCaramel, pearl: SugarWorkshopColorPalette.raspberry, action: onNew)
                    SugarWorkshopRecipeCompactAction(title: "Portions", wash: SugarWorkshopColorPalette.iceBlue, pearl: SugarWorkshopColorPalette.blueberryBlue, action: onPortions)
                }
                if count > 0 {
                    SugarWorkshopRecipeCompactAction(title: "Favorites", selected: favoritesOnly, wash: SugarWorkshopColorPalette.berryPink, pearl: SugarWorkshopColorPalette.raspberry, action: onFavorites)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(SugarWorkshopSpacing.regular)
        .sugarWorkshopRestAffordance(radius: 28)
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }

    private var detail: String {
        if count == 0 { return "Save a dessert you actually make." }
        if favoritesOnly { return "Showing favorites only." }
        if favoriteCount > 0 { return "\(favoriteCount) marked favorite." }
        return "Game orders stay out of this book."
    }
}

struct SugarWorkshopRecipeCompactAction: View {
    let title: String
    var selected = false
    var wash: Color = SugarWorkshopColorPalette.vanilla
    var pearl: Color = SugarWorkshopColorPalette.raspberry
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SugarWorkshopCandyChip(title: title, isSelected: selected, wash: wash, pearl: pearl, density: .compact)
        }
        .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
    }
}

struct SugarWorkshopRecipeFilterMiss: View {
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("No recipes match")
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Text("Try another word, or clear the filters.")
                .font(SugarWorkshopTypography.captionQuiet())
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            Button("Clear filters", action: onClear)
                .font(SugarWorkshopTypography.labelCompact())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
        }
        .padding(SugarWorkshopSpacing.regular)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sugarWorkshopRestAffordance(radius: 24)
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopRecipeBand: View {
    let title: String
    let recipes: [SugarWorkshopStoredKitchenRecipeDocument]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .padding(.horizontal, SugarWorkshopSpacing.regular)
                .padding(.top, SugarWorkshopSpacing.regular)
                .padding(.bottom, SugarWorkshopSpacing.compact)
            ForEach(Array(recipes.enumerated()), id: \.element.id) { index, recipe in
                if index > 0 {
                    Rectangle()
                        .fill(SugarWorkshopSemanticColor.separator)
                        .frame(height: 1)
                        .padding(.horizontal, SugarWorkshopSpacing.regular)
                }
                Button(action: { applicationState.recipePath.append(.recipeDetail(recipe.id)) }) {
                    SugarWorkshopRecipeRow(recipe: recipe)
                }
                .buttonStyle(SugarWorkshopCardPressButtonStyle())
            }
        }
        .padding(.bottom, SugarWorkshopSpacing.tiny)
        .sugarWorkshopRestAffordance(radius: 26)
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopRecipeRow: View {
    let recipe: SugarWorkshopStoredKitchenRecipeDocument

    var body: some View {
        HStack(alignment: .center, spacing: SugarWorkshopSpacing.compact) {
            SugarWorkshopStoredPhoto(fileName: recipe.photoFileName, side: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(recipe.name)
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .lineLimit(1)
                Text(timingLine)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                    .lineLimit(1)
            }
            Spacer(minLength: SugarWorkshopSpacing.compact)
            if recipe.isFavorite {
                SugarWorkshopCandyChip(
                    title: "Fav",
                    isSelected: true,
                    wash: SugarWorkshopColorPalette.goldenCaramel,
                    pearl: SugarWorkshopColorPalette.raspberry,
                    density: .compact
                )
                .fixedSize()
            }
            Image(systemName: "chevron.right")
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
        }
        .padding(.horizontal, SugarWorkshopSpacing.regular)
        .padding(.vertical, SugarWorkshopSpacing.compact)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var timingLine: String {
        let minutes = recipe.preparationMinutes + recipe.cookingMinutes
        if minutes > 0 { return "\(recipe.servingCount) servings, \(minutes) min" }
        return "\(recipe.servingCount) servings"
    }
}

struct SugarWorkshopStoredPhoto: View {
    let fileName: String
    let side: CGFloat
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph

    var body: some View {
        Group {
            if let image = container.photos?.load(fileName) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                SugarWorkshopAssetSlot(assetCatalogName: "SugarWorkshopRecipePhoto", emojiFallback: "📷", width: side * 0.7, height: side * 0.7)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.imageWell, style: .continuous))
    }
}

struct SugarWorkshopSavedRecipeReadingScreen: View {
    let recipeIdentifier: UUID
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopSavedRecipeReadingPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: presenter.recipe?.name ?? "Recipe", subtitle: presenter.recipe?.category.title, onBack: { applicationState.recipePath.removeLast() }, sceneAssetName: "Dessert Kingdom") {
            SugarWorkshopSavedRecipeReadingBody(presenter: presenter, recipeIdentifier: recipeIdentifier)
        }
        .onAppear { presenter.load(container, id: recipeIdentifier) }
        .onChange(of: applicationState.revision) { _ in presenter.load(container, id: recipeIdentifier) }
        .overlay {
            if presenter.confirmDelete {
                SugarWorkshopConfirmationOverlay(title: "Delete recipe", message: "This removes the recipe and its photo from this device.", confirmTitle: "Delete", onConfirm: { presenter.delete(container, state: applicationState) }, onCancel: { presenter.confirmDelete = false })
            }
        }
    }
}

final class SugarWorkshopSavedRecipeReadingPresenter: ObservableObject {
    @Published var recipe: SugarWorkshopStoredKitchenRecipeDocument?
    @Published var failure = ""
    @Published var confirmDelete = false
    @Published var pantry: [SugarWorkshopStoredPantryIngredientEntry] = []

    func load(_ container: SugarWorkshopRuntimeDependencyGraph, id: UUID) {
        do {
            recipe = try container.recipes?.recipe(id: id)
            pantry = try container.pantry?.all() ?? []
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    func toggleFavorite(_ container: SugarWorkshopRuntimeDependencyGraph) {
        guard var recipe, let recipes = container.recipes else { return }
        recipe.isFavorite.toggle()
        recipe.updatedAt = Date()
        do {
            try recipes.save(recipe)
            try refresh(container)
            self.recipe = recipe
            container.applicationState.bump()
        } catch {
            failure = error.localizedDescription
        }
    }

    func duplicate(_ container: SugarWorkshopRuntimeDependencyGraph, state: SugarWorkshopLiveNavigationSession) {
        guard let recipe, let recipes = container.recipes, let photos = container.photos else { return }
        do {
            let copyPhoto = try photos.duplicate(recipe.photoFileName)
            let now = Date()
            let copy = SugarWorkshopStoredKitchenRecipeDocument(
                id: UUID(),
                name: "Copy of \(recipe.name)",
                category: recipe.category,
                servingCount: recipe.servingCount,
                preparationMinutes: recipe.preparationMinutes,
                cookingMinutes: recipe.cookingMinutes,
                notes: recipe.notes,
                isFavorite: false,
                photoFileName: copyPhoto,
                createdAt: now,
                updatedAt: now,
                ingredients: recipe.ingredients.map { SugarWorkshopStoredRecipeIngredientLine(id: UUID(), name: $0.name, quantity: $0.quantity, unit: $0.unit, sortIndex: $0.sortIndex) },
                steps: recipe.steps.map { SugarWorkshopStoredPreparationStepLine(id: UUID(), text: $0.text, sortIndex: $0.sortIndex) }
            )
            try recipes.save(copy)
            try refresh(container)
            state.bump()
            state.recipePath.append(.recipeDetail(copy.id))
        } catch {
            failure = error.localizedDescription
        }
    }

    func delete(_ container: SugarWorkshopRuntimeDependencyGraph, state: SugarWorkshopLiveNavigationSession) {
        guard let recipes = container.recipes else { return }
        do {
            let photo = try recipes.delete(id: recipeIdentifierFallback)
            container.photos?.delete(photo)
            try refresh(container)
            state.bump()
            confirmDelete = false
            if state.recipePath.isEmpty == false { state.recipePath.removeLast() }
        } catch {
            failure = error.localizedDescription
        }
    }

    private var recipeIdentifierFallback: UUID { recipe?.id ?? UUID() }

    private func refresh(_ container: SugarWorkshopRuntimeDependencyGraph) throws {
        guard let achievements = container.achievements, let levels = container.levels, let orders = container.orders, let recipes = container.recipes, let pantry = container.pantry, let shopping = container.shopping else { return }
        try container.recorder.refreshAchievements(achievements: achievements, levels: levels, orders: orders, recipes: recipes, pantry: pantry, shopping: shopping, preferences: container.preferences)
    }
}

struct SugarWorkshopSavedRecipeReadingBody: View {
    @ObservedObject var presenter: SugarWorkshopSavedRecipeReadingPresenter
    let recipeIdentifier: UUID
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            if let recipe = presenter.recipe {
                SugarWorkshopStoredPhoto(fileName: recipe.photoFileName, side: 180)
                    .frame(maxWidth: .infinity)
                Text(recipe.notes.isEmpty ? "No notes yet." : recipe.notes)
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                Text("Prep \(recipe.preparationMinutes) min, cook \(recipe.cookingMinutes) min, \(recipe.servingCount) servings.")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.quietText)
                Text("Pantry check")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                Text("Compare this recipe with your saved ingredients. Names and compatible units must match.")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                ForEach(SugarWorkshopInventoryEngine.compare(recipe: recipe, pantry: presenter.pantry, desiredServings: recipe.servingCount)) { item in
                    Text("\(item.name): \(pantryStatus(item))")
                        .font(SugarWorkshopTypography.bodyReading())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                }
                SugarWorkshopPrimaryButton(title: "Shop for this recipe") {
                    applicationState.shoppingRecipeSelection = recipe.id
                    applicationState.openShopping()
                    applicationState.activeSheet = .shoppingBuilder
                }
                ForEach(recipe.ingredients) { ingredient in
                    Text("\(SugarWorkshopShoppingListEngine.formatted(ingredient.quantity)) \(ingredient.unit.title) \(ingredient.name)")
                        .font(SugarWorkshopTypography.bodyReading())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                }
                ForEach(recipe.steps) { step in
                    Text("\(step.sortIndex + 1). \(step.text)")
                        .font(SugarWorkshopTypography.bodyReading())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                }
                SugarWorkshopPrimaryButton(title: recipe.isFavorite ? "Remove favorite" : "Mark favorite") { presenter.toggleFavorite(container) }
                SugarWorkshopSecondaryButton(title: "Edit") { applicationState.activeSheet = .recipeEditor(recipe.id) }
                SugarWorkshopSecondaryButton(title: "Duplicate") { presenter.duplicate(container, state: applicationState) }
                SugarWorkshopSecondaryButton(title: "Scale portions") { applicationState.recipePath.append(.portionScaler(recipe.id)) }
                SugarWorkshopSecondaryButton(title: "Delete") { presenter.confirmDelete = true }
            }
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
    }
    private func pantryStatus(_ item: SugarWorkshopPantryComparison) -> String {
        switch item.status {
        case .enough: return "enough"
        case .missing: return "missing"
        case .insufficient: return "have \(SugarWorkshopShoppingListEngine.formatted(item.available ?? 0)) of \(SugarWorkshopShoppingListEngine.formatted(item.required)) \(item.unit.title)"
        case .incompatible: return "check units in Pantry"
        }
    }

}
