import SwiftUI
import Combine

final class SugarWorkshopPortionPresenter: ObservableObject {
    @Published var recipes: [SugarWorkshopStoredKitchenRecipeDocument] = []
    @Published var selected: UUID?
    @Published var desired = 1
    @Published var failure = ""
    @Published var savedNotice = ""

    var recipe: SugarWorkshopStoredKitchenRecipeDocument? { recipes.first { $0.id == selected } }

    func load(_ container: SugarWorkshopRuntimeDependencyGraph, initial: UUID?) {
        recipes = (try? container.recipes?.all()) ?? []
        if selected == nil { selected = initial ?? recipes.first?.id }
        if let recipe { desired = recipe.servingCount }
    }

    func rows() -> [(String, String)] {
        guard let recipe else { return [] }
        return recipe.ingredients.map { ingredient in
            let scaled = SugarWorkshopRecipeCalculator.adjustedQuantity(original: ingredient.quantity, originalServings: recipe.servingCount, desiredServings: desired)
            let text = scaled.map { "\(SugarWorkshopShoppingListEngine.formatted($0)) \(ingredient.unit.title)" } ?? "Unavailable"
            return (ingredient.name, text)
        }
    }

    func saveCopy(_ container: SugarWorkshopRuntimeDependencyGraph) {
        guard let recipe, let recipes = container.recipes else {
            failure = "Choose a recipe first."
            return
        }
        guard recipe.servingCount > 0, desired > 0 else {
            failure = "Enter a number above zero."
            return
        }
        do {
            let now = Date()
            var ingredients: [SugarWorkshopStoredRecipeIngredientLine] = []
            for ingredient in recipe.ingredients {
                guard let quantity = SugarWorkshopRecipeCalculator.adjustedQuantity(original: ingredient.quantity, originalServings: recipe.servingCount, desiredServings: desired) else {
                    failure = "Enter a number above zero."
                    return
                }
                ingredients.append(SugarWorkshopStoredRecipeIngredientLine(id: UUID(), name: ingredient.name, quantity: quantity, unit: ingredient.unit, sortIndex: ingredient.sortIndex))
            }
            let copy = SugarWorkshopStoredKitchenRecipeDocument(id: UUID(), name: "\(recipe.name) for \(desired) servings", category: recipe.category, servingCount: desired, preparationMinutes: recipe.preparationMinutes, cookingMinutes: recipe.cookingMinutes, notes: recipe.notes, isFavorite: false, photoFileName: "", createdAt: now, updatedAt: now, ingredients: ingredients, steps: recipe.steps.map { SugarWorkshopStoredPreparationStepLine(id: UUID(), text: $0.text, sortIndex: $0.sortIndex) })
            try recipes.save(copy)
            container.applicationState.bump()
            failure = ""
            savedNotice = "Saved the adjusted recipe."
        } catch {
            failure = error.localizedDescription
        }
    }

    func addToShopping(_ container: SugarWorkshopRuntimeDependencyGraph) {
        guard let recipe, let shopping = container.shopping, let pantry = container.pantry else {
            failure = "Choose a recipe first."
            return
        }
        do {
            let proposed = SugarWorkshopShoppingListEngine.proposedItems(from: [SugarWorkshopShoppingRequest(recipe: recipe, desiredServings: desired)], pantry: try pantry.all(), excludingPantry: false)
            var list = try shopping.activeList()
            list.items.append(contentsOf: proposed)
            list.updatedAt = Date()
            try shopping.save(list)
            container.applicationState.bump()
            failure = ""
            savedNotice = "Added to the shopping list."
        } catch {
            failure = error.localizedDescription
        }
    }
}

struct SugarWorkshopPortionScreen: View {
    let initialRecipeIdentifier: UUID?
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopPortionPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Portion Calculator", subtitle: "Same units, new servings", onBack: { applicationState.recipePath.removeLast() }, sceneAssetName: "Dessert Kingdom") {
            SugarWorkshopPortionBody(presenter: presenter)
        }
        .onAppear { presenter.load(container, initial: initialRecipeIdentifier) }
    }
}

struct SugarWorkshopPortionBody: View {
    @ObservedObject var presenter: SugarWorkshopPortionPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            if presenter.recipes.isEmpty {
                SugarWorkshopInlineEmpty(emoji: "🍰", asset: "SugarWorkshopEmptyPortion", title: "No recipe to scale", message: "Save a recipe before you change the serving count.", actionTitle: "Write a recipe") {
                    container.applicationState.activeSheet = .recipeEditor(nil)
                }
            } else {
                SugarWorkshopPortionPicker(presenter: presenter)
                if let recipe = presenter.recipe {
                    Text("Original servings \(recipe.servingCount)")
                        .font(SugarWorkshopTypography.bodyReading())
                        .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                }
                SugarWorkshopQuantityStepper(title: "Desired servings", value: $presenter.desired, range: 1...500)
                ForEach(Array(presenter.rows().enumerated()), id: \.offset) { _, row in
                    HStack {
                        Text(row.0).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                        Spacer()
                        Text(row.1).font(SugarWorkshopTypography.labelCompact()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                    }
                }
                SugarWorkshopPrimaryButton(title: "Save adjusted recipe") { presenter.saveCopy(container) }
                SugarWorkshopSecondaryButton(title: "Add to shopping list") { presenter.addToShopping(container) }
            }
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
            if presenter.savedNotice.isEmpty == false { Text(presenter.savedNotice).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.primaryText) }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
    }
}

struct SugarWorkshopPortionPicker: View {
    @ObservedObject var presenter: SugarWorkshopPortionPresenter

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("Recipe").font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            ForEach(presenter.recipes) { recipe in
                Button(action: {
                    presenter.selected = recipe.id
                    presenter.desired = recipe.servingCount
                }) {
                    Text(recipe.name)
                        .font(SugarWorkshopTypography.labelCompact())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(SugarWorkshopSpacing.regular)
                        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.chip, style: .continuous).fill(presenter.selected == recipe.id ? SugarWorkshopSemanticColor.chipSelected : SugarWorkshopSemanticColor.chipRest))
                }
                .buttonStyle(SugarWorkshopCardPressButtonStyle())
            }
        }
    }
}
