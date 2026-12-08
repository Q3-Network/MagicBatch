import Foundation

struct SugarWorkshopAchievementDefinition: Identifiable, Equatable {
    var identifier: String
    var title: String
    var detail: String
    var emojiFallback: String
    var assetCatalogName: String
    var id: String { identifier }
}

enum SugarWorkshopAchievementCatalog {
    static let openedWorkshop = "openedWorkshop"
    static let firstLevelCleared = "firstLevelCleared"
    static let tenStars = "tenStars"
    static let thirtyStars = "thirtyStars"
    static let chapterCleared = "chapterCleared"
    static let tenOrders = "tenOrders"
    static let firstRecipe = "firstRecipe"
    static let firstPantryItem = "firstPantryItem"
    static let shoppingCompleted = "shoppingCompleted"
    static let favoriteRecipe = "favoriteRecipe"
    static let fiveDesserts = "fiveDesserts"
    static let allLevels = "allLevels"
    static let threeStarLevel = "threeStarLevel"
    static let generousMoves = "generousMoves"

    static let all: [SugarWorkshopAchievementDefinition] = [
        SugarWorkshopAchievementDefinition(identifier: openedWorkshop, title: "Workshop open", detail: "Finish the welcome tour.", emojiFallback: "🧁", assetCatalogName: "SugarWorkshopAchievementOpened"),
        SugarWorkshopAchievementDefinition(identifier: firstLevelCleared, title: "First order", detail: "Clear any level.", emojiFallback: "🍓", assetCatalogName: "SugarWorkshopAchievementFirstLevel"),
        SugarWorkshopAchievementDefinition(identifier: tenStars, title: "Ten stars", detail: "Collect 10 stars.", emojiFallback: "⭐", assetCatalogName: "SugarWorkshopAchievementTenStars"),
        SugarWorkshopAchievementDefinition(identifier: thirtyStars, title: "Thirty stars", detail: "Collect 30 stars.", emojiFallback: "🌟", assetCatalogName: "SugarWorkshopAchievementThirtyStars"),
        SugarWorkshopAchievementDefinition(identifier: chapterCleared, title: "Chapter complete", detail: "Clear every level in a chapter.", emojiFallback: "🍰", assetCatalogName: "SugarWorkshopAchievementChapter"),
        SugarWorkshopAchievementDefinition(identifier: tenOrders, title: "Ten orders", detail: "Finish 10 dessert orders.", emojiFallback: "🍩", assetCatalogName: "SugarWorkshopAchievementOrders"),
        SugarWorkshopAchievementDefinition(identifier: firstRecipe, title: "First recipe", detail: "Save a personal recipe.", emojiFallback: "📖", assetCatalogName: "SugarWorkshopAchievementRecipe"),
        SugarWorkshopAchievementDefinition(identifier: firstPantryItem, title: "Pantry started", detail: "Record a pantry ingredient.", emojiFallback: "🧺", assetCatalogName: "SugarWorkshopAchievementPantry"),
        SugarWorkshopAchievementDefinition(identifier: shoppingCompleted, title: "Market run", detail: "Finish a shopping list.", emojiFallback: "🛒", assetCatalogName: "SugarWorkshopAchievementShopping"),
        SugarWorkshopAchievementDefinition(identifier: favoriteRecipe, title: "House favorite", detail: "Mark a recipe as a favorite.", emojiFallback: "💛", assetCatalogName: "SugarWorkshopAchievementFavorite"),
        SugarWorkshopAchievementDefinition(identifier: fiveDesserts, title: "Five desserts", detail: "Unlock 5 collection desserts.", emojiFallback: "🍨", assetCatalogName: "SugarWorkshopAchievementDesserts"),
        SugarWorkshopAchievementDefinition(identifier: allLevels, title: "Dessert kingdom", detail: "Clear all 60 levels.", emojiFallback: "👑", assetCatalogName: "SugarWorkshopAchievementAll"),
        SugarWorkshopAchievementDefinition(identifier: threeStarLevel, title: "Perfect batch", detail: "Earn 3 stars on a level.", emojiFallback: "✨", assetCatalogName: "SugarWorkshopAchievementThree"),
        SugarWorkshopAchievementDefinition(identifier: generousMoves, title: "Moves to spare", detail: "Win a level with 5 moves left.", emojiFallback: "🎯", assetCatalogName: "SugarWorkshopAchievementMoves")
    ]
    static var gameAchievements: [SugarWorkshopAchievementDefinition] {
        let retired = [firstRecipe, firstPantryItem, shoppingCompleted, favoriteRecipe]
        return all.filter { !retired.contains($0.identifier) }
    }

}

struct SugarWorkshopProgressFacts: Equatable {
    var completedLevels: Int
    var totalStars: Int
    var completedOrders: Int
    var bestScore: Int
    var averageMoves: Double?
    var chapterClears: Int
    var unlockedDesserts: Int
    var savedRecipes: Int
    var favoriteRecipes: Int
    var pantryCount: Int
    var completedShoppingLists: Int
    var hasThreeStarLevel: Bool
    var generousMoveWin: Bool
}

enum SugarWorkshopAchievementEvaluator {
    static func identifiers(for facts: SugarWorkshopProgressFacts, includeWorkshopOpening: Bool) -> [String] {
        var earned: [String] = []
        if includeWorkshopOpening { earned.append(SugarWorkshopAchievementCatalog.openedWorkshop) }
        if facts.completedLevels >= 1 { earned.append(SugarWorkshopAchievementCatalog.firstLevelCleared) }
        if facts.totalStars >= 10 { earned.append(SugarWorkshopAchievementCatalog.tenStars) }
        if facts.totalStars >= 30 { earned.append(SugarWorkshopAchievementCatalog.thirtyStars) }
        if facts.chapterClears >= 1 { earned.append(SugarWorkshopAchievementCatalog.chapterCleared) }
        if facts.completedOrders >= 10 { earned.append(SugarWorkshopAchievementCatalog.tenOrders) }
        if facts.savedRecipes >= 1 { earned.append(SugarWorkshopAchievementCatalog.firstRecipe) }
        if facts.pantryCount >= 1 { earned.append(SugarWorkshopAchievementCatalog.firstPantryItem) }
        if facts.completedShoppingLists >= 1 { earned.append(SugarWorkshopAchievementCatalog.shoppingCompleted) }
        if facts.favoriteRecipes >= 1 { earned.append(SugarWorkshopAchievementCatalog.favoriteRecipe) }
        if facts.unlockedDesserts >= 5 { earned.append(SugarWorkshopAchievementCatalog.fiveDesserts) }
        if facts.completedLevels >= 60 { earned.append(SugarWorkshopAchievementCatalog.allLevels) }
        if facts.hasThreeStarLevel { earned.append(SugarWorkshopAchievementCatalog.threeStarLevel) }
        if facts.generousMoveWin { earned.append(SugarWorkshopAchievementCatalog.generousMoves) }
        return earned
    }
}
