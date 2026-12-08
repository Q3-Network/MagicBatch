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
        SugarWorkshopScreenScaffold(title: "Pantry", subtitle: "What you have on hand") {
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
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopFittedCatalogImage(assetCatalogName: "Ingredient Pantry", height: 112)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopTextWell(title: "Search pantry", text: $presenter.query).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopChoiceChips(options: SugarWorkshopPantryCategory.allCases, title: { $0.title }, isSelected: { $0 == presenter.category }, onSelect: { presenter.category = presenter.category == $0 ? nil : $0 })
            SugarWorkshopSecondaryButton(title: "Add ingredient") { applicationState.activeSheet = .pantryEditor(nil) }
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            SugarWorkshopSecondaryButton(title: "Shopping list") { applicationState.pantryPath.append(.shoppingBoard) }
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            if presenter.failure.isEmpty == false {
                SugarWorkshopFailureBanner(message: presenter.failure).padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            pantryContent
        }
        .padding(.top, SugarWorkshopSpacing.regular)
    }

    @ViewBuilder
    private var pantryContent: some View {
        if presenter.items.isEmpty {
            SugarWorkshopInlineEmpty(emoji: "🧺", asset: "SugarWorkshopEmptyPantryShelf", title: "Nothing stored yet", message: "Add an ingredient you bought. The pantry does not invent stock.", actionTitle: "Add the first ingredient") {
                applicationState.activeSheet = .pantryEditor(nil)
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        } else if presenter.visible.isEmpty {
            SugarWorkshopInlineEmpty(emoji: "🔎", asset: "SugarWorkshopEmptyPantrySearch", title: "No pantry match", message: "Change the search or the category.", actionTitle: "Clear filters") {
                presenter.query = ""
                presenter.category = nil
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        } else {
            ForEach(presenter.grouped(), id: \.0) { band, items in
                SugarWorkshopPantryBand(title: band, items: items)
            }
        }
    }
}

struct SugarWorkshopPantryBand: View {
    let title: String
    let items: [SugarWorkshopStoredPantryIngredientEntry]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text(title).font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            ForEach(items) { item in
                Button(action: { applicationState.pantryPath.append(.pantryDetail(item.id)) }) {
                    SugarWorkshopPantryRow(item: item)
                }
                .buttonStyle(SugarWorkshopCardPressButtonStyle())
            }
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.sheet, style: .continuous).fill(bandFill))
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }

    private var bandFill: Color {
        switch title {
        case "Expired", "Within three days": return SugarWorkshopSemanticColor.warningSurface
        case "Within a week": return SugarWorkshopSemanticColor.successSurface
        default: return SugarWorkshopSemanticColor.raisedSurface
        }
    }
}

struct SugarWorkshopPantryRow: View {
    let item: SugarWorkshopStoredPantryIngredientEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name).font(SugarWorkshopTypography.titleCard()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                Text("\(SugarWorkshopShoppingListEngine.formatted(item.quantity)) \(item.unit.title)").font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            }
            Spacer()
            if item.isLowStock {
                Text("Low").font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            }
        }
        .padding(SugarWorkshopSpacing.regular)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.card, style: .continuous).fill(SugarWorkshopSemanticColor.cardSurface))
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
        SugarWorkshopScreenScaffold(title: item?.name ?? "Ingredient", subtitle: item?.category.title, onBack: { applicationState.pantryPath.removeLast() }) {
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
        SugarWorkshopScreenScaffold(title: itemIdentifier == nil ? "Add ingredient" : "Edit ingredient", onBack: { container.applicationState.activeSheet = nil }) {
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
