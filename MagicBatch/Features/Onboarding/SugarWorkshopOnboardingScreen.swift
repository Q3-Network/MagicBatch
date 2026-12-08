import SwiftUI
import Combine

struct SugarWorkshopOnboardingScreen: View {
    var onFinished: () -> Void
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation
    @StateObject private var presenter = SugarWorkshopOnboardingPresenter()

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                SugarWorkshopOnboardingPage(step: presenter.step, verticalSizeClass: verticalSizeClass, presenter: presenter)
                    .frame(maxWidth: .infinity, alignment: .top)
            }
            .scrollDismissesKeyboard(.interactively)
            SugarWorkshopOnboardingFooter(
                presenter: presenter,
                onFinished: { presenter.finish(container: container, onFinished: onFinished) },
                onSkip: { presenter.skip(container: container, onFinished: onFinished) }
            )
        }
        .animation(SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.onboardingStep, reduceMotion: reduceMotion, calm: calmAnimation), value: presenter.step)
        .sugarWorkshopScreenBackground()
        .sugarWorkshopDismissKeyboardOnOutsideTap()
    }
}

final class SugarWorkshopOnboardingPresenter: ObservableObject {
    @Published var step = 0
    @Published var workshopName = ""
    @Published var favorite: SugarWorkshopFictionalDessertCategory = .fruitDesserts
    @Published var stapleName = ""
    @Published var stapleQuantity = ""
    @Published var stapleUnit: SugarWorkshopMeasurementUnit = .grams
    @Published var failure = ""

    func advance() {
        guard canAdvance else { return }
        if step < 3 { step += 1 }
    }

    var canAdvance: Bool {
        if step == 2 { return true }
        if step == 3 { return workshopName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false && stapleIsValid }
        return true
    }

    var stapleIsValid: Bool {
        let name = stapleName.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return true }
        return SugarWorkshopNumberParsing.finiteNonNegative(from: stapleQuantity) != nil
    }

    func finish(container: SugarWorkshopRuntimeDependencyGraph, onFinished: () -> Void) {
        let name = workshopName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.isEmpty == false, stapleIsValid else {
            failure = "Name your workshop to continue."
            return
        }
        commit(name: name, container: container, onFinished: onFinished)
    }

    func skip(container: SugarWorkshopRuntimeDependencyGraph, onFinished: () -> Void) {
        let typed = workshopName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = typed.isEmpty ? container.preferences.workshopDisplayName : typed
        commit(name: name, container: container, onFinished: onFinished)
    }

    private func commit(name: String, container: SugarWorkshopRuntimeDependencyGraph, onFinished: () -> Void) {
        do {
            container.preferences.workshopDisplayName = name
            container.preferences.favoriteCategory = favorite
            container.applicationState.workshopName = name
            container.applicationState.favoriteCategory = favorite
            if let pantry = container.pantry {
                try saveStaple(into: pantry)
            }
            if let achievements = container.achievements, let levels = container.levels, let orders = container.orders, let recipes = container.recipes, let pantry = container.pantry, let shopping = container.shopping {
                try container.recorder.refreshAchievements(achievements: achievements, levels: levels, orders: orders, recipes: recipes, pantry: pantry, shopping: shopping, preferences: container.preferences, includeWorkshopOpening: true)
            }
            container.preferences.onboardingFinished = true
            container.applicationState.bump()
            failure = ""
            onFinished()
        } catch {
            failure = error.localizedDescription
        }
    }

    private func saveStaple(into pantry: SugarWorkshopPantryRepository) throws {
        let name = stapleName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.isEmpty == false, let quantity = SugarWorkshopNumberParsing.finiteNonNegative(from: stapleQuantity) else { return }
        let existing = try pantry.all()
        if existing.contains(where: { SugarWorkshopInventoryEngine.namesMatch($0.name, name) }) { return }
        let now = Date()
        try pantry.save(SugarWorkshopStoredPantryIngredientEntry(id: UUID(), name: name, category: .other, quantity: quantity, unit: stapleUnit, lowStockThreshold: 1, purchaseDate: nil, expirationDate: nil, notes: "", createdAt: now, updatedAt: now))
    }
}

struct SugarWorkshopOnboardingPage: View {
    let step: Int
    let verticalSizeClass: UserInterfaceSizeClass?
    @ObservedObject var presenter: SugarWorkshopOnboardingPresenter

    var body: some View {
        Group {
            if verticalSizeClass == .compact {
                HStack(alignment: .center, spacing: SugarWorkshopSpacing.comfortable) {
                    mark
                    copy
                }
            } else {
                VStack(spacing: SugarWorkshopSpacing.generous) {
                    mark
                    copy
                }
            }
        }
        .padding(SugarWorkshopSpacing.comfortable)
    }

    private var mark: some View {
        SugarWorkshopFittedCatalogImage(
            assetCatalogName: artworkName,
            height: verticalSizeClass == .compact ? 88 : 148,
            emojiFallback: emoji
        )
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            Text(title).font(SugarWorkshopTypography.displayHero()).foregroundStyle(SugarWorkshopSemanticColor.primaryText).fixedSize(horizontal: false, vertical: true)
            Text(message).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText).fixedSize(horizontal: false, vertical: true)
            if step == 2 { favoritePicker }
            if step == 3 { nameFields }
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
        }
    }

    private var favoritePicker: some View {
        SugarWorkshopChoiceChips(options: SugarWorkshopFictionalDessertCategory.allCases, title: { $0.title }, isSelected: { $0 == presenter.favorite }, onSelect: { presenter.favorite = $0 })
            .padding(.horizontal, -SugarWorkshopSpacing.comfortable)
    }

    private var nameFields: some View {
        VStack(spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopTextWell(title: "Workshop name", text: $presenter.workshopName)
            SugarWorkshopTextWell(title: "A staple you already have", text: $presenter.stapleName)
            SugarWorkshopTextWell(title: "Quantity", text: $presenter.stapleQuantity)
            SugarWorkshopChoiceChips(options: SugarWorkshopMeasurementUnit.allCases, title: { $0.title }, isSelected: { $0 == presenter.stapleUnit }, onSelect: { presenter.stapleUnit = $0 })
                .padding(.horizontal, -SugarWorkshopSpacing.comfortable)
        }
    }

    private var title: String {
        switch step {
        case 0: return "Chain the ingredients"
        case 1: return "A real recipe bench"
        case 2: return "What do you like to bake"
        default: return "Name your workshop"
        }
    }

    private var message: String {
        switch step {
        case 0: return "Drag through neighboring ingredients in the order a dessert asks for. Plan the path. Moves are limited."
        case 1: return "Write your own recipes, scale portions, track the pantry, and build a shopping list. The game formulas stay fictional."
        case 2: return "This choice highlights a shelf in your dessert collection."
        default: return "Add one ingredient you already keep, or leave it blank. Nothing here is invented for you."
        }
    }

    private var emoji: String {
        switch step {
        case 0: return "🍓"
        case 1: return "📖"
        case 2: return "🍰"
        default: return "🧁"
        }
    }

    private var artworkName: String {
        switch step {
        case 0: return "Ingredient Chain"
        case 1: return "Recipe Collection"
        case 2: return "Dessert Workshop"
        default: return "Splash Screen"
        }
    }
}

struct SugarWorkshopOnboardingFooter: View {
    @ObservedObject var presenter: SugarWorkshopOnboardingPresenter
    var onFinished: () -> Void
    var onSkip: () -> Void

    var body: some View {
        VStack(spacing: SugarWorkshopSpacing.regular) {
            HStack(spacing: SugarWorkshopSpacing.compact) {
                ForEach(0..<4, id: \.self) { index in
                    Capsule()
                        .fill(index == presenter.step ? SugarWorkshopSemanticColor.accent : SugarWorkshopSemanticColor.raisedSurface)
                        .frame(width: index == presenter.step ? 28 : 10, height: 8)
                }
            }
            SugarWorkshopSecondaryButton(title: "Skip", action: onSkip)
            SugarWorkshopPrimaryButton(title: presenter.step == 3 ? "Start mixing" : "Continue", isEnabled: presenter.canAdvance) {
                if presenter.step == 3 { onFinished() } else { presenter.advance() }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.bottom, SugarWorkshopSpacing.generous)
        .background(SugarWorkshopSemanticColor.screenBackground)
    }
}
