import SwiftUI
import Combine

struct SugarWorkshopOnboardingScreen: View {
    var onFinished: () -> Void
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation
    @StateObject private var presenter = SugarWorkshopOnboardingPresenter()

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header
                    Spacer(minLength: 8)
                    artwork(height: min(max(geometry.size.height * 0.30, 130), 260))
                    Spacer(minLength: 12)
                    contentCard
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
        }
        .background {
            LinearGradient(colors: [SugarWorkshopColorPalette.berryPink, SugarWorkshopColorPalette.vanilla, SugarWorkshopColorPalette.peach], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
        }
        .sugarWorkshopDismissKeyboardOnOutsideTap()
    }

    private var header: some View {
        HStack {
            Text("MAGIC BATCH")
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Capsule().fill(SugarWorkshopColorPalette.cream.opacity(0.94)))
            Spacer()
            Button("Skip") { presenter.skip(container: container, onFinished: onFinished) }
                .font(SugarWorkshopTypography.buttonLabel())
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                .padding(.horizontal, 18).padding(.vertical, 10)
                .background(Capsule().fill(SugarWorkshopColorPalette.cream.opacity(0.94)))
        }
        .padding(.horizontal, 20).padding(.top, 12)
    }

    private func artwork(height: CGFloat) -> some View {
        ZStack {
            Circle().fill(SugarWorkshopColorPalette.cream.opacity(0.48))
                .frame(width: height * 0.9, height: height * 0.9)
            Circle().stroke(Color.white.opacity(0.6), lineWidth: 3)
                .frame(width: height * 0.9, height: height * 0.9)
            HStack(spacing: -8) {
                ingredientBadge(artworkIngredients[0], size: height * 0.30, rotation: -12)
                ingredientBadge(artworkIngredients[1], size: height * 0.40, rotation: 0)
                    .offset(y: -height * 0.06)
                ingredientBadge(artworkIngredients[2], size: height * 0.30, rotation: 12)
            }
            Text("✦")
                .font(.system(size: height * 0.14, weight: .bold))
                .foregroundStyle(SugarWorkshopColorPalette.raspberry.opacity(0.8))
                .offset(x: -height * 0.42, y: -height * 0.30)
            Text("✦")
                .font(.system(size: height * 0.10, weight: .bold))
                .foregroundStyle(SugarWorkshopColorPalette.raspberry.opacity(0.65))
                .offset(x: height * 0.42, y: height * 0.25)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .accessibilityHidden(true)
    }

    private func ingredientBadge(_ name: String, size: CGFloat, rotation: Double) -> some View {
        SugarWorkshopFittedCatalogImage(assetCatalogName: name, height: size * 0.72)
            .frame(width: size, height: size)
            .background(Circle().fill(SugarWorkshopColorPalette.frosting))
            .overlay(Circle().stroke(SugarWorkshopColorPalette.goldenCaramel, lineWidth: 3))
            .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.18), radius: 5, y: 4)
            .rotationEffect(.degrees(rotation))
    }

    private var artworkIngredients: [String] {
        switch presenter.step {
        case 0: return ["Strawberry", "Blueberry", "Lemon"]
        case 1: return ["Cherry", "Candy", "Strawberry"]
        case 2: return ["Chocolate", "Lollipop", "Marshmallow"]
        default: return ["Blueberry", "Strawberry", "Candy"]
        }
    }

    private var contentCard: some View {
        VStack(spacing: 14) {
            pageIndicator
            Text("STEP \(presenter.step + 1) OF 4")
                .font(SugarWorkshopTypography.captionQuiet())
                .tracking(1.5)
                .foregroundStyle(SugarWorkshopColorPalette.raspberry)
            ZStack(alignment: .top) {
                ForEach(0..<4, id: \.self) { step in
                    VStack(spacing: 14) {
                        Text(title(for: step))
                            .font(SugarWorkshopTypography.displayHero())
                            .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(message(for: step))
                            .font(SugarWorkshopTypography.bodyReading())
                            .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(step == presenter.step ? 1 : 0)
                    .allowsHitTesting(step == presenter.step)
                    .accessibilityHidden(step != presenter.step)
                }
            }
            if !presenter.failure.isEmpty { SugarWorkshopFailureBanner(message: presenter.failure) }
            SugarWorkshopPrimaryButton(title: presenter.step == 3 ? "Start mixing" : "Continue", isEnabled: presenter.canAdvance) {
                if presenter.step == 3 { presenter.finish(container: container, onFinished: onFinished) }
                else { presenter.advance() }
            }
        }
        .padding(.horizontal, 24).padding(.top, 24).padding(.bottom, 24)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(SugarWorkshopColorPalette.cream)
                .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).stroke(Color.white.opacity(0.85), lineWidth: 3))
                .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.25), radius: 16, y: 8)
        }
        .padding(.horizontal, 16).padding(.bottom, 16)
    }

    private var pageIndicator: some View {
        HStack(spacing: 7) {
            ForEach(0..<4, id: \.self) { index in
                let active = index == presenter.step
                let complete = index < presenter.step
                Capsule()
                    .fill(LinearGradient(
                        colors: active ? [SugarWorkshopColorPalette.berryPink, SugarWorkshopColorPalette.raspberry] :
                            (complete ? [SugarWorkshopColorPalette.goldenCaramel, SugarWorkshopColorPalette.goldenCaramel] : [SugarWorkshopColorPalette.vanilla, SugarWorkshopColorPalette.vanilla]),
                        startPoint: .top, endPoint: .bottom
                    ))
                    .frame(width: active ? 34 : 14, height: 14)
                    .overlay(Capsule().stroke(Color.white.opacity(active ? 0.95 : 0.7), lineWidth: 1.5))
                    .overlay(alignment: .top) {
                        Capsule().fill(Color.white.opacity(active ? 0.5 : 0.25))
                            .frame(width: active ? 18 : 6, height: 3)
                            .padding(.top, 2)
                    }
                    .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.22), radius: 2, y: 2)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(SugarWorkshopColorPalette.cocoa.opacity(0.12)))
        .animation(reduceMotion || calmAnimation ? nil : .spring(response: 0.32, dampingFraction: 0.78), value: presenter.step)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(presenter.step + 1) of 4")
    }

    private func title(for step: Int) -> String {
        switch step {
        case 0: return "Turn the candy tray"
        case 1: return "Collect shining stars"
        case 2: return "Grow your workshop"
        default: return "Your sweet adventure"
        }
    }

    private func message(for step: Int) -> String {
        switch step {
        case 0: return "Tap a sweet to select four, then mix left or right. Match three sweets in a row."
        case 1: return "Complete dessert orders and earn up to three stars on every level."
        case 2: return "Use your hard-earned stars to unlock permanent upgrades for your next challenge."
        default: return "Get ready to mix sweets and explore a world of magical levels."
        }
    }


}

final class SugarWorkshopOnboardingPresenter: ObservableObject {
    @Published var step = 0
    @Published var favorite: SugarWorkshopFictionalDessertCategory = .fruitDesserts
    @Published var stapleName = ""
    @Published var stapleQuantity = ""
    @Published var stapleUnit: SugarWorkshopMeasurementUnit = .grams
    @Published var failure = ""

    func advance() {
        guard canAdvance else { return }
        if step < 3 { step += 1 }
    }

    var canAdvance: Bool { true }

    var stapleIsValid: Bool {
        let name = stapleName.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return true }
        return SugarWorkshopNumberParsing.finiteNonNegative(from: stapleQuantity) != nil
    }

    func finish(container: SugarWorkshopRuntimeDependencyGraph, onFinished: () -> Void) {
        commit(container: container, onFinished: onFinished)
    }

    func skip(container: SugarWorkshopRuntimeDependencyGraph, onFinished: () -> Void) {
        commit(container: container, onFinished: onFinished)
    }

    private func commit(container: SugarWorkshopRuntimeDependencyGraph, onFinished: () -> Void) {
        do {
            container.preferences.favoriteCategory = favorite
            container.applicationState.favoriteCategory = favorite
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

