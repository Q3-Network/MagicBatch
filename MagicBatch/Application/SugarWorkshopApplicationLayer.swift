import Combine
import SwiftUI

enum SugarWorkshopPrimarySection: Int, CaseIterable, Identifiable {
    case workshop
    case play
    case recipes
    case pantry
    case progress
    case collection

    static var allCases: [SugarWorkshopPrimarySection] { [.workshop, .play, .collection, .progress] }

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .workshop: return "Workshop"
        case .play: return "Play"
        case .recipes: return "Recipes"
        case .pantry: return "Pantry"
        case .progress: return "Progress"
        case .collection: return "Desserts"
        }
    }

    var emojiFallback: String {
        switch self {
        case .workshop: return "🧁"
        case .play: return "🎯"
        case .recipes: return "📖"
        case .pantry: return "🧺"
        case .progress: return "🌟"
        case .collection: return "🍰"
        }
    }

    var assetCatalogName: String { self == .collection ? "Recipes" : title }
    var selectedAssetCatalogName: String { assetCatalogName }
}

enum SugarWorkshopDestination: Hashable {
    case levelBoard(Int)
    case matchResults(Int)
    case dessertAlbum
    case dessertDetail(String)
    case recipeDetail(UUID)
    case portionScaler(UUID?)
    case pantryDetail(UUID)
    case shoppingBoard
    case achievementWall
}

enum SugarWorkshopPresentedEditorSheet: Identifiable, Hashable {
    case recipeEditor(UUID?)
    case pantryEditor(UUID?)
    case shoppingBuilder
    case manualShoppingItem
    case settings

    var id: String {
        switch self {
        case .recipeEditor(let identifier): return "recipeEditor\(identifier?.uuidString ?? "new")"
        case .pantryEditor(let identifier): return "pantryEditor\(identifier?.uuidString ?? "new")"
        case .shoppingBuilder: return "shoppingBuilder"
        case .manualShoppingItem: return "manualShoppingItem"
        case .settings: return "settings"
        }
    }
}

final class SugarWorkshopLiveNavigationSession: ObservableObject {
    @Published var section: SugarWorkshopPrimarySection = .workshop
    @Published var workshopPath: [SugarWorkshopDestination] = []
    @Published var playPath: [SugarWorkshopDestination] = []
    @Published var selectedWorld: Int?
    @Published var recipePath: [SugarWorkshopDestination] = []
    @Published var pantryPath: [SugarWorkshopDestination] = []
    @Published var progressPath: [SugarWorkshopDestination] = []
    @Published var collectionPath: [SugarWorkshopDestination] = []
    @Published var activeSheet: SugarWorkshopPresentedEditorSheet?
    @Published var shoppingRecipeSelection: UUID?
    @Published var latestOutcome: SugarWorkshopMatchOutcome?
    @Published var failureMessage: String?
    @Published var hapticFeedbackEnabled = true
    @Published var calmAnimationEnabled = false
    @Published var workshopName = "My Workshop"
    @Published var favoriteCategory: SugarWorkshopFictionalDessertCategory = .fruitDesserts
    @Published var revision = 0

    func bump() { revision += 1 }

    func openLevel(_ identifier: Int) {
        if (1...60).contains(identifier) { selectedWorld = (identifier - 1) / 10 + 1 }
        section = .play
        playPath = [.levelBoard(identifier)]
    }

    func openRecipe(_ identifier: UUID) {
        section = .recipes
        recipePath = [.recipeDetail(identifier)]
    }

    func openShopping() {
        section = .pantry
        pantryPath = [.shoppingBoard]
    }

    func openPortion(recipe identifier: UUID?) {
        section = .recipes
        recipePath = [.portionScaler(identifier)]
    }

    func openAchievements() {
        section = .progress
        progressPath = [.achievementWall]
    }

    func openDesserts() {
        section = .collection
        collectionPath = []
    }

    func popPlay() {
        guard playPath.isEmpty == false else { return }
        playPath.removeLast()
    }

    func closePlayToMap() {
        playPath = []
    }
}

final class SugarWorkshopRuntimeDependencyGraph: ObservableObject {
    let preferences: SugarWorkshopPreferenceGateway
    let keyboardRelay: SugarWorkshopKeyboardHeightRelay
    let applicationState: SugarWorkshopLiveNavigationSession
    let recorder = SugarWorkshopVictoryRecorder()
    let engine = SugarWorkshopGameEngine()
    private(set) var levels: SugarWorkshopLevelProgressRepository?
    private(set) var matches: SugarWorkshopActiveMatchRepository?
    private(set) var orders: SugarWorkshopOrderHistoryRepository?
    private(set) var achievements: SugarWorkshopAchievementRepository?
    private(set) var tallies: SugarWorkshopIngredientTallyRepository?
    private(set) var recipes: SugarWorkshopRecipeRepository?
    private(set) var pantry: SugarWorkshopPantryRepository?
    private(set) var shopping: SugarWorkshopShoppingRepository?
    private(set) var photos: SugarWorkshopPhotoFileStore?
    private var stack: SugarWorkshopOnDevicePersistenceStack?

    init() {
        preferences = SugarWorkshopPreferenceGateway()
        keyboardRelay = SugarWorkshopKeyboardHeightRelay()
        applicationState = SugarWorkshopLiveNavigationSession()
        applicationState.hapticFeedbackEnabled = preferences.hapticFeedbackEnabled
        preferences.calmAnimationEnabled = false
        applicationState.calmAnimationEnabled = false
        applicationState.workshopName = preferences.workshopDisplayName
        applicationState.favoriteCategory = preferences.favoriteCategory
    }

    func loadPersistence() throws {
        if stack != nil { return }
        let stack = try SugarWorkshopOnDevicePersistenceStack()
        let photos = try SugarWorkshopPhotoFileStore()
        let gateway = SugarWorkshopManagedPersistenceGateway(stack: stack)
        self.stack = stack
        self.photos = photos
        levels = SugarWorkshopLevelProgressRepository(gateway: gateway)
        matches = SugarWorkshopActiveMatchRepository(gateway: gateway)
        orders = SugarWorkshopOrderHistoryRepository(gateway: gateway)
        achievements = SugarWorkshopAchievementRepository(gateway: gateway)
        tallies = SugarWorkshopIngredientTallyRepository(gateway: gateway)
        recipes = SugarWorkshopRecipeRepository(gateway: gateway)
        pantry = SugarWorkshopPantryRepository(gateway: gateway)
        shopping = SugarWorkshopShoppingRepository(gateway: gateway)
    }

    func eraseAll() throws {
        guard let stack else { throw SugarWorkshopPersistenceFailure.saveFailed }
        try stack.deleteEverything()
        photos?.deleteAll()
        preferences.resetWorkshopPreferences()
        applicationState.workshopName = preferences.workshopDisplayName
        applicationState.favoriteCategory = preferences.favoriteCategory
        applicationState.calmAnimationEnabled = preferences.calmAnimationEnabled
        applicationState.hapticFeedbackEnabled = preferences.hapticFeedbackEnabled
        applicationState.workshopPath = []
        applicationState.playPath = []
        applicationState.selectedWorld = nil
        applicationState.recipePath = []
        applicationState.pantryPath = []
        applicationState.progressPath = []
        applicationState.collectionPath = []
        applicationState.latestOutcome = nil
        applicationState.activeSheet = nil
        applicationState.bump()
    }
}

enum SugarWorkshopLaunchPhase {
    case splash
    case onboarding
    case ready
}

final class SugarWorkshopLaunchPresenter: ObservableObject {
    @Published var phase: SugarWorkshopLaunchPhase = .splash
    @Published var percent: Int = 0
    @Published var failure = ""
    private var started = false

    func start(container: SugarWorkshopRuntimeDependencyGraph) {
        guard started == false else { return }
        started = true
        Task { await run(container) }
    }

    func retry(container: SugarWorkshopRuntimeDependencyGraph) {
        failure = ""
        percent = 0
        Task { await run(container) }
    }

    func finishOnboarding() {
        phase = .ready
    }

    private func run(_ container: SugarWorkshopRuntimeDependencyGraph) async {
        percent = 12
        try? await Task.sleep(nanoseconds: 140_000_000)
        do {
            try container.loadPersistence()
        } catch {
            failure = error.localizedDescription
            started = false
            return
        }
        percent = 48
        try? await Task.sleep(nanoseconds: 140_000_000)
        _ = SugarWorkshopLevelCatalog.configurations.count
        percent = 76
        try? await Task.sleep(nanoseconds: 140_000_000)
        let finished = container.preferences.onboardingFinished
        percent = 100
        try? await Task.sleep(nanoseconds: 180_000_000)
        phase = finished ? .ready : .onboarding
    }
}
