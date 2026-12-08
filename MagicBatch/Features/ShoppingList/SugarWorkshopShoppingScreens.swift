import SwiftUI
import Combine

final class SugarWorkshopShoppingPresenter: ObservableObject {
    @Published var list: SugarWorkshopStoredShoppingListDocument?
    @Published var finishedCount = 0
    @Published var failure = ""
    @Published var quantityDrafts: [UUID: String] = [:]

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            guard let shopping = container.shopping else { return }
            let lists = try shopping.all()
            list = try shopping.activeList()
            finishedCount = lists.filter(\.isCompleted).count
            var drafts: [UUID: String] = [:]
            list?.items.forEach { drafts[$0.id] = SugarWorkshopShoppingListEngine.formatted($0.quantity) }
            quantityDrafts = drafts
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    func toggle(_ item: SugarWorkshopStoredShoppingListLine, container: SugarWorkshopRuntimeDependencyGraph) {
        mutate(container) { list in
            guard let index = list.items.firstIndex(where: { $0.id == item.id }) else { return }
            list.items[index].isPurchased.toggle()
        }
    }

    func saveQuantity(_ item: SugarWorkshopStoredShoppingListLine, container: SugarWorkshopRuntimeDependencyGraph) {
        guard let text = quantityDrafts[item.id], let quantity = SugarWorkshopNumberParsing.finiteNonNegative(from: text) else {
            failure = "Enter a number above zero."
            return
        }
        mutate(container) { list in
            guard let index = list.items.firstIndex(where: { $0.id == item.id }) else { return }
            list.items[index].quantity = quantity
        }
    }

    func clearPurchased(_ container: SugarWorkshopRuntimeDependencyGraph) {
        mutate(container) { list in
            list.items.removeAll { $0.isPurchased }
        }
    }

    func finish(_ container: SugarWorkshopRuntimeDependencyGraph) {
        guard var current = list, current.items.isEmpty == false, current.items.allSatisfy(\.isPurchased) else {
            failure = "Mark every item purchased before finishing the list."
            return
        }
        do {
            current.isCompleted = true
            current.updatedAt = Date()
            try container.shopping?.save(current)
            try refreshAchievements(container)
            container.applicationState.bump()
            reload(container)
        } catch {
            failure = error.localizedDescription
        }
    }

    var shareText: String {
        guard let list else { return "" }
        return SugarWorkshopShoppingListEngine.shareText(for: list)
    }

    private func mutate(_ container: SugarWorkshopRuntimeDependencyGraph, change: (inout SugarWorkshopStoredShoppingListDocument) -> Void) {
        guard var current = list, let shopping = container.shopping else { return }
        change(&current)
        current.updatedAt = Date()
        do {
            try shopping.save(current)
            container.applicationState.bump()
            reload(container)
        } catch {
            failure = error.localizedDescription
        }
    }

    private func refreshAchievements(_ container: SugarWorkshopRuntimeDependencyGraph) throws {
        guard let achievements = container.achievements, let levels = container.levels, let orders = container.orders, let recipes = container.recipes, let pantry = container.pantry, let shopping = container.shopping else { return }
        try container.recorder.refreshAchievements(achievements: achievements, levels: levels, orders: orders, recipes: recipes, pantry: pantry, shopping: shopping, preferences: container.preferences)
    }
}

struct SugarWorkshopShoppingScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopShoppingPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Shopping List", subtitle: "\(presenter.finishedCount) finished lists", onBack: pop) {
            SugarWorkshopShoppingBody(presenter: presenter)
        }
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }

    private func pop() {
        if applicationState.pantryPath.isEmpty == false {
            applicationState.pantryPath.removeLast()
        } else if applicationState.workshopPath.isEmpty == false {
            applicationState.workshopPath.removeLast()
        }
    }
}

struct SugarWorkshopShoppingBody: View {
    @ObservedObject var presenter: SugarWorkshopShoppingPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopSecondaryButton(title: "Add a line") { applicationState.activeSheet = .manualShoppingItem }
            SugarWorkshopSecondaryButton(title: "From recipes") { applicationState.activeSheet = .shoppingBuilder }
            if let list = presenter.list, list.items.isEmpty {
                SugarWorkshopInlineEmpty(emoji: "🛒", asset: "SugarWorkshopEmptyMarket", title: "The list is clear", message: "Add what you need, or generate lines from saved recipes.", actionTitle: "Add a line") {
                    applicationState.activeSheet = .manualShoppingItem
                }
            } else if let list = presenter.list {
                ForEach(SugarWorkshopPantryCategory.allCases) { category in
                    SugarWorkshopShoppingCategoryBlock(category: category, items: list.items.filter { $0.category == category }, presenter: presenter)
                }
                SugarWorkshopPrimaryButton(title: "Clear purchased") { presenter.clearPurchased(container) }
                SugarWorkshopSecondaryButton(title: "Finish list") { presenter.finish(container) }
                ShareLink(item: presenter.shareText) {
                    Text("Share list")
                        .font(SugarWorkshopTypography.buttonLabel())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: SugarWorkshopSpacing.buttonHeight)
                        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.button, style: .continuous).fill(SugarWorkshopSemanticColor.raisedSurface))
                }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            }
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
    }
}

struct SugarWorkshopShoppingCategoryBlock: View {
    let category: SugarWorkshopPantryCategory
    let items: [SugarWorkshopStoredShoppingListLine]
    @ObservedObject var presenter: SugarWorkshopShoppingPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph

    var body: some View {
        if items.isEmpty == false {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
                Text(category.title).font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                ForEach(items) { item in
                    SugarWorkshopShoppingListLineRow(item: item, presenter: presenter)
                }
            }
        }
    }
}

struct SugarWorkshopShoppingListLineRow: View {
    let item: SugarWorkshopStoredShoppingListLine
    @ObservedObject var presenter: SugarWorkshopShoppingPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Button(action: { presenter.toggle(item, container: container) }) {
                Text(item.isPurchased ? "Purchased \(item.name)" : "Need \(item.name)")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            SugarWorkshopTextWell(title: item.unit.title, text: draft)
            Button("Save quantity") { presenter.saveQuantity(item, container: container) }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
        }
        .padding(SugarWorkshopSpacing.regular)
        .sugarWorkshopRestAffordance(fill: item.isPurchased ? SugarWorkshopSemanticColor.successSurface : SugarWorkshopSemanticColor.cardSurface)
    }

    private var draft: Binding<String> {
        Binding(get: { presenter.quantityDrafts[item.id] ?? "" }, set: { presenter.quantityDrafts[item.id] = $0 })
    }
}

final class SugarWorkshopShoppingBuilderPresenter: ObservableObject {
    @Published var recipes: [SugarWorkshopStoredKitchenRecipeDocument] = []
    @Published var selected: Set<UUID> = []
    @Published var servings: [UUID: Int] = [:]
    @Published var excludePantry = true
    @Published var failure = ""

    func load(_ container: SugarWorkshopRuntimeDependencyGraph) {
        recipes = (try? container.recipes?.all()) ?? []
        recipes.forEach { servings[$0.id] = $0.servingCount }
        if let recipeID = container.applicationState.shoppingRecipeSelection,
           recipes.contains(where: { $0.id == recipeID }) {
            selected = [recipeID]
        }
        container.applicationState.shoppingRecipeSelection = nil
    }

    func generate(_ container: SugarWorkshopRuntimeDependencyGraph) {
        guard let shopping = container.shopping, let pantry = container.pantry else { return }
        let chosen = recipes.filter { selected.contains($0.id) }
        guard chosen.isEmpty == false else {
            failure = "Choose a recipe first."
            return
        }
        do {
            let requests = chosen.map { SugarWorkshopShoppingRequest(recipe: $0, desiredServings: servings[$0.id] ?? $0.servingCount) }
            let proposed = SugarWorkshopShoppingListEngine.proposedItems(from: requests, pantry: try pantry.all(), excludingPantry: excludePantry)
            var list = try shopping.activeList()
            list.items.append(contentsOf: proposed.map { item in
                var copy = item
                copy.sortIndex = list.items.count + item.sortIndex
                return copy
            })
            list.updatedAt = Date()
            try shopping.save(list)
            container.applicationState.bump()
            container.applicationState.activeSheet = nil
        } catch {
            failure = error.localizedDescription
        }
    }
}

struct SugarWorkshopShoppingBuilderScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @StateObject private var presenter = SugarWorkshopShoppingBuilderPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "From recipes", onBack: { container.applicationState.activeSheet = nil }) {
            SugarWorkshopShoppingBuilderBody(presenter: presenter)
        }
        .onAppear { presenter.load(container) }
    }
}

struct SugarWorkshopShoppingBuilderBody: View {
    @ObservedObject var presenter: SugarWorkshopShoppingBuilderPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopSwitchControl(title: "Skip pantry ingredients", detail: "Leaves out quantities you already have in a compatible unit.", isOn: $presenter.excludePantry)
            if presenter.recipes.isEmpty {
                Text("Save a recipe before generating a list.").font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            }
            ForEach(presenter.recipes) { recipe in
                SugarWorkshopShoppingRecipePick(recipe: recipe, presenter: presenter)
            }
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
            SugarWorkshopPrimaryButton(title: "Add to list") { presenter.generate(container) }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
    }
}

struct SugarWorkshopShoppingRecipePick: View {
    let recipe: SugarWorkshopStoredKitchenRecipeDocument
    @ObservedObject var presenter: SugarWorkshopShoppingBuilderPresenter

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Button(presenter.selected.contains(recipe.id) ? "Selected \(recipe.name)" : "Use \(recipe.name)") {
                if presenter.selected.contains(recipe.id) { presenter.selected.remove(recipe.id) } else { presenter.selected.insert(recipe.id) }
            }
            .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            SugarWorkshopQuantityStepper(title: "Servings", value: serving, range: 1...200)
        }
    }

    private var serving: Binding<Int> {
        Binding(get: { presenter.servings[recipe.id] ?? recipe.servingCount }, set: { presenter.servings[recipe.id] = $0 })
    }
}

final class SugarWorkshopManualShoppingPresenter: ObservableObject {
    @Published var name = ""
    @Published var quantityText = ""
    @Published var unit: SugarWorkshopMeasurementUnit = .pieces
    @Published var category: SugarWorkshopPantryCategory = .other
    @Published var failure = ""

    func save(_ container: SugarWorkshopRuntimeDependencyGraph) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { failure = "Name the item."; return }
        guard let quantity = SugarWorkshopNumberParsing.finiteNonNegative(from: quantityText), let shopping = container.shopping else {
            failure = "Enter a number above zero."
            return
        }
        do {
            var list = try shopping.activeList()
            list.items.append(SugarWorkshopStoredShoppingListLine(id: UUID(), name: trimmed, category: category, quantity: quantity, unit: unit, isPurchased: false, sortIndex: list.items.count, createdAt: Date()))
            list.updatedAt = Date()
            try shopping.save(list)
            container.applicationState.bump()
            container.applicationState.activeSheet = nil
        } catch {
            failure = error.localizedDescription
        }
    }
}

struct SugarWorkshopManualShoppingScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var keyboardRelay: SugarWorkshopKeyboardHeightRelay
    @StateObject private var presenter = SugarWorkshopManualShoppingPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Add a line", onBack: { container.applicationState.activeSheet = nil }) {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopTextWell(title: "Name", text: $presenter.name)
                SugarWorkshopTextWell(title: "Quantity", text: $presenter.quantityText)
                SugarWorkshopChoiceChips(options: SugarWorkshopMeasurementUnit.allCases, title: { $0.title }, isSelected: { $0 == presenter.unit }, onSelect: { presenter.unit = $0 })
                    .padding(.horizontal, -SugarWorkshopSpacing.comfortable)
                SugarWorkshopChoiceChips(options: SugarWorkshopPantryCategory.allCases, title: { $0.title }, isSelected: { $0 == presenter.category }, onSelect: { presenter.category = $0 })
                    .padding(.horizontal, -SugarWorkshopSpacing.comfortable)
                if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
                SugarWorkshopPrimaryButton(title: "Add to list") { presenter.save(container) }
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            .padding(.top, SugarWorkshopSpacing.regular)
            .padding(.bottom, keyboardRelay.overlap)
        }
    }
}
