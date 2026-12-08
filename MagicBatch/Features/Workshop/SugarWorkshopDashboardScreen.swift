import SwiftUI
import Combine

final class SugarWorkshopWorkshopPresenter: ObservableObject {
    @Published var levels: [SugarWorkshopStoredLevelProgressEntry] = []
    @Published var orders: [SugarWorkshopStoredFulfilledOrderEntry] = []
    @Published var desserts: [SugarWorkshopStoredDessertUnlockEntry] = []
    @Published var recipes: [SugarWorkshopStoredKitchenRecipeDocument] = []
    @Published var pantry: [SugarWorkshopStoredPantryIngredientEntry] = []
    @Published var lists: [SugarWorkshopStoredShoppingListDocument] = []
    @Published var achievements: [SugarWorkshopStoredAchievementUnlockEntry] = []
    @Published var snapshot: SugarWorkshopGameSnapshot?
    @Published var failure = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        do {
            levels = try container.levels?.all() ?? []
            orders = try container.orders?.allOrders() ?? []
            desserts = try container.orders?.allDesserts() ?? []
            recipes = try container.recipes?.all() ?? []
            pantry = try container.pantry?.all() ?? []
            lists = try container.shopping?.all() ?? []
            achievements = try container.achievements?.all() ?? []
            snapshot = try container.matches?.load()
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    var chapterTitle: String {
        let next = SugarWorkshopProgressEngine.nextPlayableIdentifier(levels: levels)
        return SugarWorkshopLevelCatalog.configuration(for: next)?.chapterTitle ?? "Fruit Garden"
    }

    var stars: Int { levels.reduce(0) { $0 + $1.bestStars } }
    var lowStock: Int { pantry.filter(\.isLowStock).count }
    var openShoppingCount: Int {
        lists.first(where: { $0.isCompleted == false })?.items.filter { $0.isPurchased == false }.count ?? 0
    }

    func continuePlay(_ container: SugarWorkshopRuntimeDependencyGraph) {
        if let snapshot, snapshot.status == .playing {
            container.applicationState.openLevel(snapshot.levelIdentifier)
            return
        }
        container.applicationState.openLevel(SugarWorkshopProgressEngine.nextPlayableIdentifier(levels: levels))
    }
}

struct SugarWorkshopDashboardScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopWorkshopPresenter()

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                SugarWorkshopDashboardBody(presenter: presenter)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .center)
            }
        }
        .ignoresSafeArea(.container, edges: .bottom)
        .background { SugarWorkshopSceneBackground(assetCatalogName: "Candy Kitchen") }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
    }
}

struct SugarWorkshopDashboardBody: View {
    @ObservedObject var presenter: SugarWorkshopWorkshopPresenter

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SugarWorkshopGameLogo()
                .padding(.bottom, SugarWorkshopSpacing.compact)
            SugarWorkshopDashboardStage(presenter: presenter)
            SugarWorkshopGameHomeActions(presenter: presenter)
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

struct SugarWorkshopGameLogo: View {
    private let letters = Array("MAGIC BATCH")

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: -1) {
                ForEach(letters.indices, id: \.self) { index in
                    let distance = Double(index) - Double(letters.count - 1) / 2
                    Text(String(letters[index]))
                        .font(.custom("PadleCandy", size: 41))
                        .foregroundStyle(SugarWorkshopColorPalette.frosting)
                        .rotationEffect(.degrees(distance * 3.2))
                        .offset(y: CGFloat(distance * distance * 0.6))
                }
            }
            .fixedSize()
            .shadow(color: SugarWorkshopColorPalette.raspberry.opacity(0.9), radius: 1, y: 3)
            .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.75), radius: 4, y: 5)
            .scaleEffect(min(1, geometry.size.width / 350))
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .center)
        }
        .frame(height: 76)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Magic Batch")
        .accessibilityAddTraits(.isHeader)
    }
}

struct SugarWorkshopDashboardStage: View {
    @ObservedObject var presenter: SugarWorkshopWorkshopPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation
    @Environment(\.scenePhase) private var scenePhase
    @State private var ingredientIndex = 0
    @State private var floating = false
    private let ingredients: [SugarWorkshopKitchenIngredientIdentity] = [.strawberry, .candy, .cherry, .chocolate, .blueberry, .lollipop]
    private var animates: Bool { !reduceMotion && !calmAnimation && scenePhase == .active && applicationState.activeSheet == nil }

    var body: some View {
        ZStack {
            SugarWorkshopFittedCatalogImage(assetCatalogName: "Dessert Workshop", height: 210)
                .frame(width: 245, height: 210)
                .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.25), radius: 14, y: 10)
                .rotationEffect(.degrees(floating ? 2 : -2))
                .offset(y: floating ? -4 : 4)
            floatingIngredient(ingredients[ingredientIndex], x: -110, y: -55, lifted: floating)
            floatingIngredient(ingredients[(ingredientIndex + 3) % ingredients.count], x: 110, y: 50, lifted: !floating)
            SugarWorkshopAssetSlot(assetCatalogName: "SugarWorkshopStatStars", emojiFallback: "⭐", width: 24, height: 24)
                .scaleEffect(floating ? 1.15 : 0.85)
                .offset(x: 115, y: -65)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 220)
        .accessibilityHidden(true)
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .task(id: animates) {
            guard animates else {
                floating = false
                return
            }
            while !Task.isCancelled {
                withAnimation(.easeInOut(duration: 1.8)) { floating.toggle() }
                do { try await Task.sleep(nanoseconds: 1_800_000_000) } catch { break }
                if floating == false {
                    withAnimation(.easeInOut(duration: 0.4)) { ingredientIndex = (ingredientIndex + 1) % ingredients.count }
                }
            }
        }
    }

    private func floatingIngredient(_ kind: SugarWorkshopKitchenIngredientIdentity, x: CGFloat, y: CGFloat, lifted: Bool) -> some View {
        SugarWorkshopAssetProvider.ingredientSlot(kind, width: 44, height: 44)
            .id(kind)
            .transition(.opacity.combined(with: .scale))
            .rotationEffect(.degrees(lifted ? 12 : -8))
            .offset(x: x, y: y + (lifted ? -7 : 7))
    }
}

struct SugarWorkshopDashboardCharms: View {
    @ObservedObject var presenter: SugarWorkshopWorkshopPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @State private var selected: String?

    var body: some View {
        VStack(spacing: SugarWorkshopSpacing.compact) {
        HStack(alignment: .top, spacing: SugarWorkshopSpacing.tiny) {
            SugarWorkshopDashboardCharm(
                title: "Stars",
                value: presenter.stars,
                emoji: "⭐",
                asset: "SugarWorkshopStatStars",
                diameter: 74,
                lift: 0,
                tilt: -7,
                wash: SugarWorkshopColorPalette.goldenCaramel,
                ink: SugarWorkshopColorPalette.cocoa,
                action: { selected = "Stars: \(presenter.stars) earned by completing puzzle levels." }
            )
            SugarWorkshopDashboardCharm(
                title: "Orders",
                value: presenter.orders.count,
                emoji: "🍩",
                asset: "SugarWorkshopStatOrders",
                diameter: 60,
                lift: 18,
                tilt: 6,
                wash: SugarWorkshopColorPalette.softBlue,
                ink: SugarWorkshopColorPalette.cocoa,
                action: { selected = "Orders: \(presenter.orders.count) dessert orders completed in the game." }
            )
            SugarWorkshopDashboardCharm(
                title: "Desserts",
                value: presenter.desserts.count,
                emoji: "🍰",
                asset: "SugarWorkshopStatDesserts",
                diameter: 68,
                lift: 6,
                tilt: -4,
                wash: SugarWorkshopColorPalette.berryPink,
                ink: SugarWorkshopColorPalette.cocoa,
                action: { selected = "Desserts: \(presenter.desserts.count) unlocked in your game collection." }
            )
            SugarWorkshopDashboardCharm(
                title: "Levels",
                value: presenter.levels.filter { $0.bestStars > 0 }.count,
                emoji: "🎯",
                asset: "Play",
                diameter: 56,
                lift: 22,
                tilt: 8,
                wash: SugarWorkshopColorPalette.peach,
                ink: SugarWorkshopColorPalette.cocoa,
                action: { selected = "Levels: \(presenter.levels.filter { $0.bestStars > 0 }.count) of 60 completed. Finish levels to unlock the next challenge." }
            )
        }
        .padding(.horizontal, SugarWorkshopSpacing.regular)
        if let selected {
            Text(selected)
                .font(SugarWorkshopTypography.bodyReading())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(SugarWorkshopSpacing.regular)
                .sugarWorkshopRestAffordance()
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        }
        }
    }
}

struct SugarWorkshopDashboardCharm: View {
    let title: String
    let value: Int
    let emoji: String
    let asset: String
    let diameter: CGFloat
    let lift: CGFloat
    let tilt: Double
    let wash: Color
    let ink: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: SugarWorkshopSpacing.compact) {
                ZStack(alignment: .top) {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [wash, wash.opacity(0.72)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 3))
                        .frame(width: diameter, height: diameter)
                        .overlay {
                            Text("\(value)")
                                .font(SugarWorkshopTypography.numeralStat())
                                .foregroundStyle(ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.4)
                                .padding(.horizontal, SugarWorkshopSpacing.tiny)
                        }
                        .padding(.top, 16)
                        .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.18), radius: 8, y: 5)
                    SugarWorkshopAssetSlot(assetCatalogName: asset, emojiFallback: emoji, width: 22, height: 22)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(SugarWorkshopColorPalette.frosting))
                        .overlay(Circle().stroke(wash, lineWidth: 2))
                }
                .rotationEffect(.degrees(tilt))
                Text(title)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, SugarWorkshopSpacing.tiny)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(SugarWorkshopColorPalette.frosting.opacity(0.9)))
            }
            .padding(.top, lift)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
        .accessibilityLabel("\(title), \(value)")
    }
}

struct SugarWorkshopGameHomeActions: View {
    @ObservedObject var presenter: SugarWorkshopWorkshopPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation
    @Environment(\.scenePhase) private var scenePhase
    @State private var animatedButton = -1
    @State private var wobble = 0.0
    private var animates: Bool { !reduceMotion && !calmAnimation && scenePhase == .active && applicationState.activeSheet == nil }

    var body: some View {
        VStack(spacing: SugarWorkshopSpacing.compact) {
            SugarWorkshopPrimaryButton(title: "Play") { presenter.continuePlay(container) }
                .modifier(SugarWorkshopHomeButtonMotion(active: animatedButton == 0, wobble: wobble))
            SugarWorkshopSecondaryButton(title: "Levels") {
                applicationState.section = .play
                applicationState.playPath = []
            }
            .modifier(SugarWorkshopHomeButtonMotion(active: animatedButton == 1, wobble: wobble))
            SugarWorkshopSecondaryButton(title: "Upgrades") {
                applicationState.section = .progress
                applicationState.progressPath = []
            }
            .modifier(SugarWorkshopHomeButtonMotion(active: animatedButton == 2, wobble: wobble))
            SugarWorkshopSecondaryButton(title: "Settings") { applicationState.activeSheet = .settings }
                .modifier(SugarWorkshopHomeButtonMotion(active: animatedButton == 3, wobble: wobble))
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .task(id: animates) {
            guard animates else { animatedButton = -1; wobble = 0; return }
            var next = 0
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 4_000_000_000) } catch { break }
                animatedButton = next
                withAnimation(.easeInOut(duration: 0.16)) { wobble = 1 }
                do { try await Task.sleep(nanoseconds: 160_000_000) } catch { break }
                withAnimation(.easeInOut(duration: 0.16)) { wobble = -1 }
                do { try await Task.sleep(nanoseconds: 160_000_000) } catch { break }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) { wobble = 0 }
                do { try await Task.sleep(nanoseconds: 350_000_000) } catch { break }
                animatedButton = -1
                next = (next + 1) % 4
            }
        }
    }
}

struct SugarWorkshopHomeButtonMotion: ViewModifier {
    let active: Bool
    let wobble: Double

    func body(content: Content) -> some View {
        content
            .scaleEffect(active ? 1 + abs(wobble) * 0.045 : 1)
            .rotationEffect(.degrees(active ? wobble * 2 : 0))
    }
}

struct SugarWorkshopDashboardBench: View {
    @ObservedObject var presenter: SugarWorkshopWorkshopPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.generous) {
            SugarWorkshopDashboardRecipeLane(recipes: Array(presenter.recipes.prefix(6)))
            HStack(alignment: .top, spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopDashboardPantryPlate(items: presenter.pantry)
                VStack(spacing: SugarWorkshopSpacing.regular) {
                    SugarWorkshopDashboardShoppingSlip(count: presenter.openShoppingCount)
                    SugarWorkshopDashboardScaleSlip()
                    SugarWorkshopDashboardAchievementSlip(records: presenter.achievements)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        }
    }
}

struct SugarWorkshopDashboardRecipeLane: View {
    let recipes: [SugarWorkshopStoredKitchenRecipeDocument]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your next bake")
                        .font(SugarWorkshopTypography.titleCard())
                    Text("Recipes, ingredients and shopping in one place.")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                }
                Spacer()
                SugarWorkshopAssetSlot(assetCatalogName: "Recipes", emojiFallback: "📖", width: 52, height: 52)
            }
            if let recipe = recipes.first {
                Button(action: { applicationState.openRecipe(recipe.id) }) {
                    HStack(spacing: SugarWorkshopSpacing.regular) {
                        SugarWorkshopStoredPhoto(fileName: recipe.photoFileName, side: 52)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(recipe.name).font(SugarWorkshopTypography.labelCompact()).lineLimit(1)
                            Text("\(recipe.ingredients.count) ingredients · \(recipe.servingCount) servings")
                                .font(SugarWorkshopTypography.captionQuiet())
                        }
                        Spacer()
                        Text("Open  ›").font(SugarWorkshopTypography.labelCompact())
                    }
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .padding(SugarWorkshopSpacing.regular)
                    .background(RoundedRectangle(cornerRadius: 20).fill(SugarWorkshopColorPalette.vanilla.opacity(0.8)))
                }
                .buttonStyle(SugarWorkshopCardPressButtonStyle())
            } else {
                Text("Pick an example or save your own recipe to see what you can make.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            }
            SugarWorkshopPrimaryButton(title: recipes.isEmpty ? "Explore recipes" : "See all recipes") {
                applicationState.section = .recipes
                applicationState.recipePath = []
            }
        }
        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
        .padding(SugarWorkshopSpacing.regular)
        .sugarWorkshopRestAffordance(fill: SugarWorkshopColorPalette.berryPink)
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }
}

struct SugarWorkshopDashboardRecipeTicket: View {
    let recipe: SugarWorkshopStoredKitchenRecipeDocument
    let wash: Color

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            HStack {
                SugarWorkshopStoredPhoto(fileName: recipe.photoFileName, side: 46)
                Spacer()
                Text(recipe.category.title).font(SugarWorkshopTypography.captionQuiet())
            }
            Text("YOUR RECIPE")
                .font(SugarWorkshopTypography.captionQuiet())
                .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(recipe.name)
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                .lineLimit(3)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text(timingLine)
                .font(SugarWorkshopTypography.captionQuiet())
                .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.62))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .frame(width: 156, height: 156, alignment: .leading)
        .sugarWorkshopRestAffordance(fill: wash.opacity(0.72), radius: 28)
    }

    private var timingLine: String {
        let minutes = recipe.preparationMinutes + recipe.cookingMinutes
        if minutes > 0 {
            return "\(recipe.servingCount) servings, \(minutes) min"
        }
        return "\(recipe.servingCount) servings"
    }
}

struct SugarWorkshopDashboardPantryPlate: View {
    let items: [SugarWorkshopStoredPantryIngredientEntry]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
                HStack(alignment: .top) {
                    SugarWorkshopAssetSlot(assetCatalogName: "Pantry", emojiFallback: "🧺", width: 36, height: 36)
                    Spacer(minLength: SugarWorkshopSpacing.tiny)
                    Text("\(items.count)")
                        .font(SugarWorkshopTypography.numeralStat())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                Text("Pantry")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                Text(detail)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(SugarWorkshopSpacing.comfortable)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                SugarWorkshopPanelShape(radius: 32)
                    .fill(
                        LinearGradient(
                            colors: [
                                SugarWorkshopColorPalette.peach.opacity(0.95),
                                SugarWorkshopColorPalette.vanilla.opacity(0.8)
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

    private var detail: String {
        if items.isEmpty { return "Add what you already have on hand." }
        let low = items.filter(\.isLowStock).count
        if low > 0 { return "\(low) at the line you set." }
        return "Every jar sits above the line you set."
    }

    private func open() {
        if items.isEmpty {
            applicationState.activeSheet = .pantryEditor(nil)
        } else {
            applicationState.section = .pantry
        }
    }
}

struct SugarWorkshopDashboardShoppingSlip: View {
    let count: Int
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        Button(action: { applicationState.openShopping() }) {
            HStack(alignment: .center, spacing: SugarWorkshopSpacing.compact) {
                Text("\(count)")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(SugarWorkshopColorPalette.frosting.opacity(0.9)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Shopping")
                        .font(SugarWorkshopTypography.titleCard())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(count == 0 ? "Nothing waiting." : "\(count) still to buy.")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(SugarWorkshopSpacing.regular)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { slipFill(SugarWorkshopColorPalette.iceBlue, radius: 20) }
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
    }
}

struct SugarWorkshopDashboardScaleSlip: View {
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        Button(action: { applicationState.openPortion(recipe: nil) }) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Scale")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                Text("Change servings for a saved recipe.")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(SugarWorkshopSpacing.regular)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { slipFill(SugarWorkshopColorPalette.goldenCaramel, radius: 24) }
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
    }
}

struct SugarWorkshopDashboardAchievementSlip: View {
    let records: [SugarWorkshopStoredAchievementUnlockEntry]
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Achievements")
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(detail)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(SugarWorkshopSpacing.regular)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { slipFill(SugarWorkshopColorPalette.berryPink, radius: 28) }
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
    }

    private var detail: String {
        guard records.isEmpty == false else { return "Win a level to earn the first." }
        let latest = records.max(by: { $0.createdAt < $1.createdAt })
        let match = SugarWorkshopAchievementCatalog.all.first { $0.identifier == latest?.achievementIdentifier }
        return "\(records.count) earned. Latest is \(match?.title ?? "Workshop")."
    }

    private func open() {
        if records.isEmpty {
            applicationState.openLevel(1)
        } else {
            applicationState.openAchievements()
        }
    }
}

private func slipFill(_ color: Color, radius: CGFloat) -> some View {
    SugarWorkshopPanelShape(radius: radius)
        .fill(
            LinearGradient(
                colors: [color.opacity(0.95), SugarWorkshopColorPalette.frosting.opacity(0.72)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .sugarWorkshopSoftLift()
}

struct SugarWorkshopInlineEmpty: View {
    let emoji: String
    let asset: String
    let title: String
    let message: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            HStack(alignment: .top, spacing: SugarWorkshopSpacing.regular) {
                SugarWorkshopEmptyIconWell(assetCatalogName: asset, emoji: emoji)
                VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                    SugarWorkshopEmptyTitleText(text: title).multilineTextAlignment(.leading)
                    SugarWorkshopEmptyMessageText(text: message).multilineTextAlignment(.leading)
                }
            }
            Button(action: action) {
                SugarWorkshopButtonArtwork(assetCatalogName: "Primary Button", fallback: SugarWorkshopSemanticColor.accent)
                    .overlay {
                        Text(actionTitle)
                            .font(SugarWorkshopTypography.buttonLabel())
                            .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                            .lineLimit(2)
                            .minimumScaleFactor(0.75)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
                    }
            }
            .buttonStyle(SugarWorkshopEmptyCallPressStyle())
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .sugarWorkshopRestAffordance()
    }
}
