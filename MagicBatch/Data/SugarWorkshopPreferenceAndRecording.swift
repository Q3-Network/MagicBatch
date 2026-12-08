import Foundation
import UIKit

enum SugarWorkshopPreferenceKey {
    static let onboardingFinished = "sugarWorkshopOnboardingFinishedFlag"
    static let workshopDisplayName = "sugarWorkshopWorkshopDisplayName"
    static let hapticFeedbackEnabled = "sugarWorkshopHapticFeedbackEnabled"
    static let calmAnimationEnabled = "sugarWorkshopCalmAnimationEnabled"
    static let favoriteCategoryRaw = "sugarWorkshopFavoriteDessertCategory"
    static let generousMoveWin = "sugarWorkshopGenerousMoveWinRecorded"
    static let upgradeRanks = "sugarWorkshopUpgradeRanks"
}

final class SugarWorkshopPreferenceGateway {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var onboardingFinished: Bool {
        get { defaults.object(forKey: SugarWorkshopPreferenceKey.onboardingFinished) as? Bool ?? false }
        set { defaults.set(newValue, forKey: SugarWorkshopPreferenceKey.onboardingFinished) }
    }

    var workshopDisplayName: String {
        get {
            let stored = defaults.string(forKey: SugarWorkshopPreferenceKey.workshopDisplayName) ?? ""
            return stored.isEmpty ? "My Workshop" : stored
        }
        set { defaults.set(newValue, forKey: SugarWorkshopPreferenceKey.workshopDisplayName) }
    }

    var hapticFeedbackEnabled: Bool {
        get { defaults.object(forKey: SugarWorkshopPreferenceKey.hapticFeedbackEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: SugarWorkshopPreferenceKey.hapticFeedbackEnabled) }
    }

    var calmAnimationEnabled: Bool {
        get { defaults.object(forKey: SugarWorkshopPreferenceKey.calmAnimationEnabled) as? Bool ?? false }
        set { defaults.set(newValue, forKey: SugarWorkshopPreferenceKey.calmAnimationEnabled) }
    }

    var favoriteCategory: SugarWorkshopFictionalDessertCategory {
        get {
            let raw = defaults.string(forKey: SugarWorkshopPreferenceKey.favoriteCategoryRaw) ?? SugarWorkshopFictionalDessertCategory.fruitDesserts.rawValue
            return SugarWorkshopFictionalDessertCategory(rawValue: raw) ?? .fruitDesserts
        }
        set { defaults.set(newValue.rawValue, forKey: SugarWorkshopPreferenceKey.favoriteCategoryRaw) }
    }

    var generousMoveWin: Bool {
        get { defaults.bool(forKey: SugarWorkshopPreferenceKey.generousMoveWin) }
        set { defaults.set(newValue, forKey: SugarWorkshopPreferenceKey.generousMoveWin) }
    }

    var upgradeRanks: Int {
        get { max(0, defaults.integer(forKey: SugarWorkshopPreferenceKey.upgradeRanks)) }
        set { defaults.set(newValue, forKey: SugarWorkshopPreferenceKey.upgradeRanks) }
    }

    func mechanicSeen(_ topic: SugarWorkshopMechanicTopic) -> Bool {
        defaults.bool(forKey: topic.preferenceKey)
    }

    func setMechanicSeen(_ topic: SugarWorkshopMechanicTopic) {
        defaults.set(true, forKey: topic.preferenceKey)
    }

    func resetWorkshopPreferences() {
        workshopDisplayName = "My Workshop"
        favoriteCategory = .fruitDesserts
        generousMoveWin = false
        upgradeRanks = 0
        calmAnimationEnabled = false
        hapticFeedbackEnabled = true
        for topic in SugarWorkshopMechanicTopic.allCases {
            defaults.set(false, forKey: topic.preferenceKey)
        }
    }
}

final class SugarWorkshopPhotoFileStore {
    private let folder: URL

    init() throws {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        folder = base.appendingPathComponent("SugarWorkshopRecipePhotos", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    func saveJPEG(_ data: Data) throws -> String {
        guard let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.82) else {
            throw SugarWorkshopPersistenceFailure.photoFailed
        }
        let name = UUID().uuidString + ".jpg"
        try jpeg.write(to: folder.appendingPathComponent(name), options: .atomic)
        return name
    }

    func load(_ name: String) -> UIImage? {
        guard name.isEmpty == false else { return nil }
        return UIImage(contentsOfFile: folder.appendingPathComponent(name).path)
    }

    func delete(_ name: String) {
        guard name.isEmpty == false else { return }
        try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
    }

    func duplicate(_ name: String) throws -> String {
        guard let image = load(name), let data = image.jpegData(compressionQuality: 0.82) else { return "" }
        return try saveJPEG(data)
    }

    func deleteAll() {
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
}

final class SugarWorkshopVictoryRecorder {
    func record(
        snapshot: SugarWorkshopGameSnapshot,
        levels: SugarWorkshopLevelProgressRepository,
        orders: SugarWorkshopOrderHistoryRepository,
        tallies: SugarWorkshopIngredientTallyRepository,
        achievements: SugarWorkshopAchievementRepository,
        matches: SugarWorkshopActiveMatchRepository,
        preferences: SugarWorkshopPreferenceGateway,
        recipes: SugarWorkshopRecipeRepository,
        pantry: SugarWorkshopPantryRepository,
        shopping: SugarWorkshopShoppingRepository
    ) throws -> SugarWorkshopMatchOutcome {
        let engine = SugarWorkshopGameEngine()
        let outcome = engine.outcome(from: snapshot)
        guard outcome.won else {
            try matches.clear()
            return outcome
        }
        try levels.recordVictory(levelIdentifier: outcome.levelIdentifier, score: outcome.score, stars: outcome.stars, movesUsed: outcome.movesUsed)
        for order in snapshot.orders where order.isFulfilled {
            try orders.record(orderIdentifier: order.identifier, levelIdentifier: snapshot.levelIdentifier, dessertIdentifier: order.dessertIdentifier)
        }
        try tallies.add(counts: outcome.collectedKindCounts)
        if outcome.movesRemaining >= 5 {
            preferences.generousMoveWin = true
        }
        try matches.clear()
        try refreshAchievements(achievements: achievements, levels: levels, orders: orders, recipes: recipes, pantry: pantry, shopping: shopping, preferences: preferences)
        return outcome
    }

    func refreshAchievements(
        achievements: SugarWorkshopAchievementRepository,
        levels: SugarWorkshopLevelProgressRepository,
        orders: SugarWorkshopOrderHistoryRepository,
        recipes: SugarWorkshopRecipeRepository,
        pantry: SugarWorkshopPantryRepository,
        shopping: SugarWorkshopShoppingRepository,
        preferences: SugarWorkshopPreferenceGateway,
        includeWorkshopOpening: Bool = false
    ) throws {
        let facts = SugarWorkshopProgressEngine.facts(
            levels: try levels.all(),
            orders: try orders.allOrders(),
            desserts: try orders.allDesserts(),
            recipes: try recipes.all(),
            pantry: try pantry.all(),
            lists: try shopping.all(),
            generousMoveWin: preferences.generousMoveWin
        )
        let identifiers = SugarWorkshopAchievementEvaluator.identifiers(for: facts, includeWorkshopOpening: includeWorkshopOpening || preferences.onboardingFinished)
        try achievements.unlock(identifiers: identifiers)
    }
}
