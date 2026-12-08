import PhotosUI
import SwiftUI
import Combine

final class SugarWorkshopRecipeListPresenter: ObservableObject {
    @Published var recipes: [SugarWorkshopStoredKitchenRecipeDocument] = []
    @Published var query = ""
    @Published var category: SugarWorkshopKitchenRecipeCategory?
    @Published var favoritesOnly = false
    @Published var failure = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            recipes = try container.recipes?.all() ?? []
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    var visible: [SugarWorkshopStoredKitchenRecipeDocument] {
        recipes.filter { recipe in
            let matchesQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || recipe.name.localizedCaseInsensitiveContains(query)
            let matchesCategory = category == nil || recipe.category == category
            let matchesFavorite = favoritesOnly == false || recipe.isFavorite
            return matchesQuery && matchesCategory && matchesFavorite
        }
    }
}

struct SugarWorkshopRecipeListScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopRecipeListPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Recipes", subtitle: "Your kitchen book") {
            SugarWorkshopRecipeListBody(presenter: presenter)
        }
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }
}

struct SugarWorkshopRecipeListBody: View {
    @ObservedObject var presenter: SugarWorkshopRecipeListPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopFittedCatalogImage(assetCatalogName: "Recipe Collection", height: 112)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopTextWell(title: "Search recipes", text: $presenter.query)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopChoiceChips(options: SugarWorkshopKitchenRecipeCategory.allCases, title: { $0.title }, isSelected: { $0 == presenter.category }, onSelect: { presenter.category = presenter.category == $0 ? nil : $0 })
            Button(presenter.favoritesOnly ? "Showing favorites" : "Show favorites") { presenter.favoritesOnly.toggle() }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopSecondaryButton(title: "New recipe") { applicationState.activeSheet = .recipeEditor(nil) }
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopSecondaryButton(title: "Portion calculator") { applicationState.recipePath.append(.portionScaler(nil)) }
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            recipeContent
        }
        .padding(.top, SugarWorkshopSpacing.regular)
    }

    @ViewBuilder
    private var recipeContent: some View {
        if presenter.recipes.isEmpty {
            SugarWorkshopInlineEmpty(emoji: "📖", asset: "SugarWorkshopEmptyRecipeBook", title: "Your recipe book is empty", message: "Save a dessert you actually make. Game orders will not be copied here.", actionTitle: "Write a recipe") {
                applicationState.activeSheet = .recipeEditor(nil)
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        } else if presenter.visible.isEmpty {
            SugarWorkshopInlineEmpty(emoji: "🔎", asset: "SugarWorkshopEmptySearch", title: "No recipes match", message: "Try another word, or clear the favorite filter.", actionTitle: "Clear search") {
                presenter.query = ""
                presenter.category = nil
                presenter.favoritesOnly = false
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        } else {
            ForEach(presenter.visible) { recipe in
                Button(action: { applicationState.recipePath.append(.recipeDetail(recipe.id)) }) {
                    SugarWorkshopRecipeRow(recipe: recipe)
                }
                .buttonStyle(SugarWorkshopCardPressButtonStyle())
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
        }
    }
}

struct SugarWorkshopRecipeRow: View {
    let recipe: SugarWorkshopStoredKitchenRecipeDocument
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph

    var body: some View {
        HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopStoredPhoto(fileName: recipe.photoFileName, side: 72)
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                Text(recipe.name).font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText).fixedSize(horizontal: false, vertical: true)
                Text(recipe.category.title).font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                Text("\(recipe.servingCount) servings").font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.quietText)
            }
            Spacer()
            if recipe.isFavorite { Text("Fav").font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.primaryText) }
        }
        .padding(SugarWorkshopSpacing.regular)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous).fill(SugarWorkshopSemanticColor.cardSurface))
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
        SugarWorkshopScreenScaffold(title: presenter.recipe?.name ?? "Recipe", subtitle: presenter.recipe?.category.title, onBack: { applicationState.recipePath.removeLast() }) {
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

    func load(_ container: SugarWorkshopRuntimeDependencyGraph, id: UUID) {
        do {
            recipe = try container.recipes?.recipe(id: id)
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
}
