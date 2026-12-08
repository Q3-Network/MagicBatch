import SwiftUI
import Combine

final class SugarWorkshopPantryPresenter: ObservableObject {
    @Published var items: [SugarWorkshopStoredPantryIngredientEntry] = []
    @Published var query = ""
    @Published var category: SugarWorkshopPantryCategory?
    @Published var failure = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            items = try container.pantry?.all() ?? []
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    var visible: [SugarWorkshopStoredPantryIngredientEntry] {
        items.filter { item in
            let matchesQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || item.name.localizedCaseInsensitiveContains(query)
            let matchesCategory = category == nil || item.category == category
            return matchesQuery && matchesCategory
        }
    }

    func grouped() -> [(String, [SugarWorkshopStoredPantryIngredientEntry])] {
        let order = ["Expired", "Within three days", "Within a week", "Later", "No date"]
        let groups = Dictionary(grouping: visible) { SugarWorkshopInventoryEngine.expirationBand(for: $0.expirationDate) }
        return order.compactMap { key in
            guard let values = groups[key], values.isEmpty == false else { return nil }
            return (key, values)
        }
    }
}

struct SugarWorkshopPantryScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopPantryPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Pantry", subtitle: "Ingredients you have at home", sceneAssetName: "Fruit Garden") {
            SugarWorkshopPantryBody(presenter: presenter)
        }
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }
}

struct SugarWorkshopPantryBody: View {
    @ObservedObject var presenter: SugarWorkshopPantryPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                Text("What is in your kitchen?")
                    .font(SugarWorkshopTypography.titleCard())
                Text(presenter.items.isEmpty ? "Add ingredients you already have. Recipes use these amounts to show what you need to buy." : "\(presenter.items.count) ingredients saved · \(presenter.items.filter(\.isLowStock).count) low in stock")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                SugarWorkshopPrimaryButton(title: "Add an ingredient") { applicationState.activeSheet = .pantryEditor(nil) }
                SugarWorkshopSecondaryButton(title: "Open shopping list") { applicationState.openShopping() }
            }
            .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            .padding(SugarWorkshopSpacing.regular)
            .sugarWorkshopRestAffordance(fill: SugarWorkshopColorPalette.peach)
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if presenter.items.isEmpty == false {
                SugarWorkshopTextWell(title: "Search pantry", text: $presenter.query)
                    .padding(.horizontal, SugarWorkshopSpacing.comfortable)
                SugarWorkshopChoiceChips(options: SugarWorkshopPantryCategory.allCases, title: { $0.title }, isSelected: { $0 == presenter.category }, onSelect: { presenter.category = presenter.category == $0 ? nil : $0 })
            }
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure)
                    .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            pantryContent
        }
        .padding(.top, SugarWorkshopSpacing.compact)
    }

    @ViewBuilder
    private var pantryContent: some View {
        if presenter.items.isEmpty {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
                Text("Start with what you have")
                    .font(SugarWorkshopTypography.titleCard())
                Text("For example: 200 grams of yogurt. Add the amount and unit on the next screen. You can edit it later.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                Button(action: { applicationState.section = .recipes }) {
                    Text("Choose a recipe  ›")
                        .font(SugarWorkshopTypography.labelCompact())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                        .padding(SugarWorkshopSpacing.compact)
                        .background(Capsule().fill(SugarWorkshopColorPalette.vanilla))
                }
                .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(SugarWorkshopSpacing.regular)
            .sugarWorkshopRestAffordance()
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        } else if presenter.visible.isEmpty {
            SugarWorkshopPantryFilterMiss {
                presenter.query = ""
                presenter.category = nil
            }
        } else {
            ForEach(presenter.grouped(), id: \.0) { band, items in
                SugarWorkshopPantryBand(title: band, items: items)
            }
        }
    }
}

struct SugarWorkshopPantryShelfHeader: View {
    let count: Int
    let lowCount: Int
    let onAdd: () -> Void
    let onShopping: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopFittedCatalogImage(assetCatalogName: "Ingredient Pantry", height: 84)
                .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
                Text(count == 0 ? "The shelf is clear" : "\(count) on the shelf")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: SugarWorkshopSpacing.compact) {
                    SugarWorkshopPantryCompactAction(title: "Add", wash: SugarWorkshopColorPalette.peach, pearl: SugarWorkshopColorPalette.cocoa, action: onAdd)
                    SugarWorkshopPantryCompactAction(title: "Shopping", wash: SugarWorkshopColorPalette.iceBlue, pearl: SugarWorkshopColorPalette.blueberryBlue, action: onShopping)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(SugarWorkshopSpacing.regular)
        .sugarWorkshopRestAffordance(radius: 28)
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }

    private var detail: String {
        if count == 0 { return "Add an ingredient you bought." }
        if lowCount > 0 { return "\(lowCount) at the line you set." }
        return "Everything sits above the line you set."
    }
}

struct SugarWorkshopPantryCompactAction: View {
    let title: String
    var wash: Color = SugarWorkshopColorPalette.vanilla
    var pearl: Color = SugarWorkshopColorPalette.raspberry
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SugarWorkshopCandyChip(title: title, wash: wash, pearl: pearl, density: .compact)
        }
        .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
    }
}

struct SugarWorkshopPantryFilterMiss: View {
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text("No pantry match")
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Text("Change the search or the category.")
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

struct SugarWorkshopPantryBand: View {
    let title: String
    let items: [SugarWorkshopStoredPantryIngredientEntry]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .padding(.horizontal, SugarWorkshopSpacing.regular)
                .padding(.top, SugarWorkshopSpacing.regular)
                .padding(.bottom, SugarWorkshopSpacing.compact)
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if index > 0 {
                    Rectangle()
                        .fill(SugarWorkshopSemanticColor.separator)
                        .frame(height: 1)
                        .padding(.horizontal, SugarWorkshopSpacing.regular)
                }
                Button(action: { applicationState.pantryPath.append(.pantryDetail(item.id)) }) {
                    SugarWorkshopPantryRow(item: item)
                }
                .buttonStyle(SugarWorkshopCardPressButtonStyle())
            }
        }
        .padding(.bottom, SugarWorkshopSpacing.tiny)
        .sugarWorkshopRestAffordance(radius: 26)
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopPantryRow: View {
    let item: SugarWorkshopStoredPantryIngredientEntry

    var body: some View {
        HStack(alignment: .center, spacing: SugarWorkshopSpacing.compact) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .lineLimit(1)
                Text("\(SugarWorkshopShoppingListEngine.formatted(item.quantity)) \(item.unit.title), \(item.category.title)")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                    .lineLimit(1)
            }
            Spacer(minLength: SugarWorkshopSpacing.compact)
            VStack(alignment: .trailing, spacing: 2) {
                if item.isLowStock {
                    SugarWorkshopCandyChip(
                        title: "Low",
                        isSelected: true,
                        wash: SugarWorkshopColorPalette.berryPink,
                        pearl: SugarWorkshopColorPalette.raspberry,
                        density: .compact
                    )
                    .fixedSize()
                }
                if item.expirationDate != nil {
                    Text(SugarWorkshopDateReading.short(item.expirationDate))
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopSemanticColor.quietText)
                        .lineLimit(1)
                }
            }
            Image(systemName: "chevron.right")
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
        }
        .padding(.horizontal, SugarWorkshopSpacing.regular)
        .padding(.vertical, SugarWorkshopSpacing.compact)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

struct SugarWorkshopStoredPantryIngredientScreen: View {
    let itemIdentifier: UUID
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @State private var item: SugarWorkshopStoredPantryIngredientEntry?
    @State private var comparisons: [SugarWorkshopPantryComparison] = []
    @State private var confirmDelete = false
    @State private var failure = ""

    var body: some View {
        SugarWorkshopScreenScaffold(title: item?.name ?? "Ingredient", subtitle: item?.category.title, onBack: { applicationState.pantryPath.removeLast() }, sceneAssetName: "Fruit Garden") {
            detail
        }
        .onAppear { reload() }
        .overlay {
            if confirmDelete {
                SugarWorkshopConfirmationOverlay(title: "Delete ingredient", message: "This removes the pantry record from this device.", confirmTitle: "Delete", onConfirm: deleteItem, onCancel: { confirmDelete = false })
            }
        }
    }

    private var detail: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            if let item {
                Text("\(SugarWorkshopShoppingListEngine.formatted(item.quantity)) \(item.unit.title)")
                    .font(SugarWorkshopTypography.numeralStat())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                Text("Low stock at \(SugarWorkshopShoppingListEngine.formatted(item.lowStockThreshold)) \(item.unit.title)")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                Text("Purchased \(SugarWorkshopDateReading.short(item.purchaseDate))")
                Text("Expires \(SugarWorkshopDateReading.short(item.expirationDate))")
                Text(item.notes.isEmpty ? "No notes." : item.notes)
                ForEach(comparisons) { comparison in
                    Text("\(comparison.name): \(statusTitle(comparison.status))")
                        .font(SugarWorkshopTypography.bodyReading())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                }
                SugarWorkshopSecondaryButton(title: "Edit") { applicationState.activeSheet = .pantryEditor(item.id) }
                SugarWorkshopSecondaryButton(title: "Delete") { confirmDelete = true }
            }
            if failure.isEmpty == false { SugarWorkshopFailureBanner(message: failure) }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
    }

    private func statusTitle(_ status: SugarWorkshopPantryComparisonStatus) -> String {
        switch status {
        case .enough: return "Enough on hand"
        case .missing: return "Missing"
        case .insufficient: return "Not enough"
        case .incompatible: return "Incompatible units"
        }
    }

    private func reload() {
        do {
            let pantry = try container.pantry?.all() ?? []
            item = pantry.first { $0.id == itemIdentifier }
            let recipes = try container.recipes?.all() ?? []
            comparisons = recipes.flatMap { recipe in
                SugarWorkshopInventoryEngine.compare(recipe: recipe, pantry: pantry, desiredServings: recipe.servingCount).filter {
                    guard let item else { return false }
                    return SugarWorkshopInventoryEngine.namesMatch($0.name, item.name)
                }
            }
        } catch {
            failure = error.localizedDescription
        }
    }

    private func deleteItem() {
        do {
            try container.pantry?.delete(id: itemIdentifier)
            try refresh()
            applicationState.bump()
            confirmDelete = false
            if applicationState.pantryPath.isEmpty == false { applicationState.pantryPath.removeLast() }
        } catch {
            failure = error.localizedDescription
        }
    }

    private func refresh() throws {
        guard let achievements = container.achievements, let levels = container.levels, let orders = container.orders, let recipes = container.recipes, let pantry = container.pantry, let shopping = container.shopping else { return }
        try container.recorder.refreshAchievements(achievements: achievements, levels: levels, orders: orders, recipes: recipes, pantry: pantry, shopping: shopping, preferences: container.preferences)
    }
}

final class SugarWorkshopPantryEditorPresenter: ObservableObject {
    @Published var name = ""
    @Published var category: SugarWorkshopPantryCategory = .other
    @Published var quantityText = ""
    @Published var unit: SugarWorkshopMeasurementUnit = .grams
    @Published var thresholdText = "1"
    @Published var purchase: Date?
    @Published var expiration: Date?
    @Published var notes = ""
    @Published var failure = ""
    private var editing: UUID?
    private var createdAt = Date()
    private var loaded = false

    func load(_ container: SugarWorkshopRuntimeDependencyGraph, id: UUID?) {
        guard loaded == false else { return }
        loaded = true
        editing = id
        guard let id, let item = (try? container.pantry?.all())?.first(where: { $0.id == id }) else { return }
        name = item.name
        category = item.category
        quantityText = SugarWorkshopShoppingListEngine.formatted(item.quantity)
        unit = item.unit
        thresholdText = SugarWorkshopShoppingListEngine.formatted(item.lowStockThreshold)
        purchase = item.purchaseDate
        expiration = item.expirationDate
        notes = item.notes
        createdAt = item.createdAt
    }

    func save(_ container: SugarWorkshopRuntimeDependencyGraph) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { failure = "Name the ingredient."; return }
        guard let quantity = SugarWorkshopNumberParsing.finiteNonNegative(from: quantityText), let threshold = SugarWorkshopNumberParsing.finiteNonNegative(from: thresholdText) else {
            failure = "Enter a number above zero."
            return
        }
        guard let pantry = container.pantry else { return }
        do {
            let item = SugarWorkshopStoredPantryIngredientEntry(id: editing ?? UUID(), name: trimmed, category: category, quantity: quantity, unit: unit, lowStockThreshold: threshold, purchaseDate: purchase, expirationDate: expiration, notes: notes.trimmingCharacters(in: .whitespacesAndNewlines), createdAt: createdAt, updatedAt: Date())
            try pantry.save(item)
            if let achievements = container.achievements, let levels = container.levels, let orders = container.orders, let recipes = container.recipes, let shopping = container.shopping {
                try container.recorder.refreshAchievements(achievements: achievements, levels: levels, orders: orders, recipes: recipes, pantry: pantry, shopping: shopping, preferences: container.preferences)
            }
            container.applicationState.bump()
            container.applicationState.activeSheet = nil
        } catch {
            failure = error.localizedDescription
        }
    }
}

struct SugarWorkshopPantryEditorScreen: View {
    let itemIdentifier: UUID?
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var keyboardRelay: SugarWorkshopKeyboardHeightRelay
    @StateObject private var presenter = SugarWorkshopPantryEditorPresenter()

    var body: some View {
        SugarWorkshopScreenScaffold(title: itemIdentifier == nil ? "Add ingredient" : "Edit ingredient", onBack: { container.applicationState.activeSheet = nil }, sceneAssetName: "Fruit Garden") {
            SugarWorkshopPantryEditorForm(presenter: presenter).padding(.bottom, keyboardRelay.overlap)
        }
        .onAppear { presenter.load(container, id: itemIdentifier) }
    }
}

struct SugarWorkshopPantryEditorForm: View {
    @ObservedObject var presenter: SugarWorkshopPantryEditorPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopTextWell(title: "Name", text: $presenter.name)
            SugarWorkshopChoiceChips(options: SugarWorkshopPantryCategory.allCases, title: { $0.title }, isSelected: { $0 == presenter.category }, onSelect: { presenter.category = $0 })
                .padding(.horizontal, -SugarWorkshopSpacing.comfortable)
            SugarWorkshopTextWell(title: "Quantity", text: $presenter.quantityText)
            SugarWorkshopChoiceChips(options: SugarWorkshopMeasurementUnit.allCases, title: { $0.title }, isSelected: { $0 == presenter.unit }, onSelect: { presenter.unit = $0 })
                .padding(.horizontal, -SugarWorkshopSpacing.comfortable)
            SugarWorkshopTextWell(title: "Low stock threshold", text: $presenter.thresholdText)
            SugarWorkshopCalendarDaySelector(title: "Purchase date", date: $presenter.purchase)
            SugarWorkshopCalendarDaySelector(title: "Expiration date", date: $presenter.expiration)
            SugarWorkshopTextWell(title: "Notes", text: $presenter.notes, axis: .vertical)
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
            SugarWorkshopPrimaryButton(title: "Save ingredient") { presenter.save(container) }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
    }
}
