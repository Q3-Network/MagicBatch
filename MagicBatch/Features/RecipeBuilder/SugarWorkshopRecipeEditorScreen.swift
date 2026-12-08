import SwiftUI
import Combine
import UIKit

final class SugarWorkshopRecipeEditorPresenter: ObservableObject {
    @Published var name = ""
    @Published var category: SugarWorkshopKitchenRecipeCategory = .fruitDesserts
    @Published var servings = 4
    @Published var preparation = 15
    @Published var cooking = 20
    @Published var notes = ""
    @Published var isFavorite = false
    @Published var ingredients: [SugarWorkshopRecipeIngredientDraft] = [SugarWorkshopRecipeIngredientDraft()]
    @Published var steps: [SugarWorkshopPreparationStepDraft] = [SugarWorkshopPreparationStepDraft()]
    @Published var photoData: Data?
    @Published var existingPhoto = ""
    @Published var failure = ""
    private var editing: UUID?
    private var createdAt = Date()
    private var loaded = false

    func load(_ container: SugarWorkshopRuntimeDependencyGraph, id: UUID?) {
        guard loaded == false else { return }
        loaded = true
        editing = id
        guard let id, let recipe = try? container.recipes?.recipe(id: id) else { return }
        name = recipe.name
        category = recipe.category
        servings = recipe.servingCount
        preparation = recipe.preparationMinutes
        cooking = recipe.cookingMinutes
        notes = recipe.notes
        isFavorite = recipe.isFavorite
        existingPhoto = recipe.photoFileName
        createdAt = recipe.createdAt
        if recipe.ingredients.isEmpty == false {
            ingredients = recipe.ingredients.map {
                SugarWorkshopRecipeIngredientDraft(id: $0.id, name: $0.name, quantityText: SugarWorkshopShoppingListEngine.formatted($0.quantity), unit: $0.unit)
            }
        }
        if recipe.steps.isEmpty == false {
            steps = recipe.steps.map { SugarWorkshopPreparationStepDraft(id: $0.id, text: $0.text) }
        }
    }

    func save(_ container: SugarWorkshopRuntimeDependencyGraph) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            failure = "Give the recipe a name."
            return
        }
        guard let recipes = container.recipes else {
            failure = "The workshop could not save this change."
            return
        }
        do {
            let ingredientRecords = try ingredientRecords()
            let stepRecords = steps.enumerated().compactMap { index, step -> SugarWorkshopStoredPreparationStepLine? in
                let text = step.text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard text.isEmpty == false else { return nil }
                return SugarWorkshopStoredPreparationStepLine(id: step.id, text: text, sortIndex: index)
            }
            let photoName = try storedPhotoName(container)
            let now = Date()
            let recipe = SugarWorkshopStoredKitchenRecipeDocument(
                id: editing ?? UUID(),
                name: trimmed,
                category: category,
                servingCount: servings,
                preparationMinutes: preparation,
                cookingMinutes: cooking,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                isFavorite: isFavorite,
                photoFileName: photoName,
                createdAt: createdAt,
                updatedAt: now,
                ingredients: ingredientRecords,
                steps: stepRecords
            )
            try recipes.save(recipe)
            try refresh(container)
            container.applicationState.bump()
            container.applicationState.activeSheet = nil
        } catch {
            failure = error.localizedDescription
        }
    }

    private func ingredientRecords() throws -> [SugarWorkshopStoredRecipeIngredientLine] {
        var records: [SugarWorkshopStoredRecipeIngredientLine] = []
        for (index, draft) in ingredients.enumerated() {
            let ingredientName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if ingredientName.isEmpty { continue }
            guard let quantity = SugarWorkshopNumberParsing.finiteNonNegative(from: draft.quantityText) else {
                throw SugarWorkshopEditorFailure.invalidQuantity(ingredientName)
            }
            records.append(SugarWorkshopStoredRecipeIngredientLine(id: draft.id, name: ingredientName, quantity: quantity, unit: draft.unit, sortIndex: index))
        }
        if records.isEmpty { throw SugarWorkshopEditorFailure.missingIngredient }
        return records
    }

    private func storedPhotoName(_ container: SugarWorkshopRuntimeDependencyGraph) throws -> String {
        guard let photoData, let photos = container.photos else { return existingPhoto }
        let name = try photos.saveJPEG(photoData)
        if existingPhoto.isEmpty == false && existingPhoto != name {
            photos.delete(existingPhoto)
        }
        return name
    }

    private func refresh(_ container: SugarWorkshopRuntimeDependencyGraph) throws {
        guard let achievements = container.achievements, let levels = container.levels, let orders = container.orders, let recipes = container.recipes, let pantry = container.pantry, let shopping = container.shopping else { return }
        try container.recorder.refreshAchievements(achievements: achievements, levels: levels, orders: orders, recipes: recipes, pantry: pantry, shopping: shopping, preferences: container.preferences)
    }
}

enum SugarWorkshopEditorFailure: LocalizedError {
    case invalidQuantity(String)
    case missingIngredient

    var errorDescription: String? {
        switch self {
        case .invalidQuantity(let name): return "Enter a quantity for \(name)."
        case .missingIngredient: return "Add at least one ingredient."
        }
    }
}

struct SugarWorkshopRecipeEditorScreen: View {
    let recipeIdentifier: UUID?
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var keyboardRelay: SugarWorkshopKeyboardHeightRelay
    @StateObject private var presenter = SugarWorkshopRecipeEditorPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: recipeIdentifier == nil ? "New recipe" : "Edit recipe", onBack: { container.applicationState.activeSheet = nil }, sceneAssetName: "Dessert Kingdom") {
            SugarWorkshopRecipeEditorForm(presenter: presenter)
                .padding(.bottom, keyboardRelay.overlap)
        }
        .onAppear { presenter.load(container, id: recipeIdentifier) }

    }
}

struct SugarWorkshopRecipeEditorForm: View {
    @ObservedObject var presenter: SugarWorkshopRecipeEditorPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopRecipeIdentityFields(presenter: presenter)
            SugarWorkshopRecipeIngredientEditor(presenter: presenter)
            SugarWorkshopRecipeStepEditor(presenter: presenter)
            SugarWorkshopSwitchControl(title: "Favorite", detail: "Favorites can be filtered in the recipe book.", isOn: $presenter.isFavorite)
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
            SugarWorkshopPrimaryButton(title: "Save recipe") { presenter.save(container) }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
    }
}

struct SugarWorkshopRecipeIdentityFields: View {
    @ObservedObject var presenter: SugarWorkshopRecipeEditorPresenter

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopTextWell(title: "Name", text: $presenter.name)
            SugarWorkshopChoiceChips(options: SugarWorkshopKitchenRecipeCategory.allCases, title: { $0.title }, isSelected: { $0 == presenter.category }, onSelect: { presenter.category = $0 })
                .padding(.horizontal, -SugarWorkshopSpacing.comfortable)
            SugarWorkshopQuantityStepper(title: "Servings", value: $presenter.servings, range: 1...200)
            SugarWorkshopQuantityStepper(title: "Preparation minutes", value: $presenter.preparation, range: 0...600)
            SugarWorkshopQuantityStepper(title: "Cooking minutes", value: $presenter.cooking, range: 0...600)
            SugarWorkshopTextWell(title: "Notes", text: $presenter.notes, axis: .vertical)
        }
    }
}

struct SugarWorkshopRecipeIngredientEditor: View {
    @ObservedObject var presenter: SugarWorkshopRecipeEditorPresenter

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            Text("Ingredients").font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            ForEach($presenter.ingredients) { $draft in
                SugarWorkshopIngredientDraftRow(draft: $draft)
            }
            Button("Add ingredient") { presenter.ingredients.append(SugarWorkshopRecipeIngredientDraft()) }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
        }
    }
}

struct SugarWorkshopIngredientDraftRow: View {
    @Binding var draft: SugarWorkshopRecipeIngredientDraft

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            SugarWorkshopTextWell(title: "Ingredient", text: $draft.name)
            SugarWorkshopTextWell(title: "Quantity", text: $draft.quantityText)
            SugarWorkshopChoiceChips(options: SugarWorkshopMeasurementUnit.allCases, title: { $0.title }, isSelected: { $0 == draft.unit }, onSelect: { draft.unit = $0 })
                .padding(.horizontal, -SugarWorkshopSpacing.comfortable)
        }
    }
}

struct SugarWorkshopRecipeStepEditor: View {
    @ObservedObject var presenter: SugarWorkshopRecipeEditorPresenter

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            Text("Steps").font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            ForEach(presenter.steps.indices, id: \.self) { index in
                SugarWorkshopStepDraftRow(presenter: presenter, index: index)
            }
            Button("Add step") { presenter.steps.append(SugarWorkshopPreparationStepDraft()) }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
        }
    }
}

struct SugarWorkshopStepDraftRow: View {
    @ObservedObject var presenter: SugarWorkshopRecipeEditorPresenter
    let index: Int

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            SugarWorkshopTextWell(title: "Step \(index + 1)", text: stepBinding)
            HStack {
                Button("Move up") { move(-1) }.buttonStyle(SugarWorkshopSurfacePressButtonStyle())
                Button("Move down") { move(1) }.buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            }
        }
    }

    private var stepBinding: Binding<String> {
        Binding(get: { presenter.steps[index].text }, set: { presenter.steps[index].text = $0 })
    }

    private func move(_ delta: Int) {
        let next = index + delta
        guard presenter.steps.indices.contains(next) else { return }
        presenter.steps.swapAt(index, next)
    }
}
