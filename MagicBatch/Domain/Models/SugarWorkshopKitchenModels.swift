import Foundation

enum SugarWorkshopMeasurementUnit: String, Codable, CaseIterable, Identifiable {
    case grams
    case kilograms
    case milliliters
    case liters
    case pieces
    case teaspoons
    case tablespoons

    var id: String { rawValue }

    var title: String {
        switch self {
        case .grams: return "Grams"
        case .kilograms: return "Kilograms"
        case .milliliters: return "Milliliters"
        case .liters: return "Liters"
        case .pieces: return "Pieces"
        case .teaspoons: return "Teaspoons"
        case .tablespoons: return "Tablespoons"
        }
    }

    var family: SugarWorkshopMeasurementFamily {
        switch self {
        case .grams, .kilograms: return .mass
        case .milliliters, .liters: return .volume
        case .teaspoons, .tablespoons: return .spoons
        case .pieces: return .pieces
        }
    }
}

enum SugarWorkshopMeasurementFamily {
    case mass
    case volume
    case spoons
    case pieces
}

enum SugarWorkshopKitchenRecipeCategory: String, Codable, CaseIterable, Identifiable {
    case fruitDesserts
    case cakes
    case cupcakes
    case iceCream
    case chocolateDesserts
    case cookies
    case candy
    case berryDesserts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fruitDesserts: return "Fruit Desserts"
        case .cakes: return "Cakes"
        case .cupcakes: return "Cupcakes"
        case .iceCream: return "Ice Cream"
        case .chocolateDesserts: return "Chocolate Desserts"
        case .cookies: return "Cookies"
        case .candy: return "Candy"
        case .berryDesserts: return "Berry Desserts"
        }
    }
}

enum SugarWorkshopPantryCategory: String, Codable, CaseIterable, Identifiable {
    case fruit
    case dairy
    case sweet
    case baking
    case flavor
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fruit: return "Fruit"
        case .dairy: return "Dairy"
        case .sweet: return "Sweet"
        case .baking: return "Baking"
        case .flavor: return "Flavor"
        case .other: return "Other"
        }
    }
}

struct SugarWorkshopRecipeIngredientDraft: Identifiable, Equatable {
    var id: UUID
    var name: String
    var quantityText: String
    var unit: SugarWorkshopMeasurementUnit

    init(id: UUID = UUID(), name: String = "", quantityText: String = "", unit: SugarWorkshopMeasurementUnit = .grams) {
        self.id = id
        self.name = name
        self.quantityText = quantityText
        self.unit = unit
    }
}

struct SugarWorkshopPreparationStepDraft: Identifiable, Equatable {
    var id: UUID
    var text: String

    init(id: UUID = UUID(), text: String = "") {
        self.id = id
        self.text = text
    }
}

struct SugarWorkshopStoredRecipeIngredientLine: Identifiable, Equatable {
    var id: UUID
    var name: String
    var quantity: Double
    var unit: SugarWorkshopMeasurementUnit
    var sortIndex: Int
}

struct SugarWorkshopStoredPreparationStepLine: Identifiable, Equatable {
    var id: UUID
    var text: String
    var sortIndex: Int
}

struct SugarWorkshopStoredKitchenRecipeDocument: Identifiable, Equatable {
    var id: UUID
    var name: String
    var category: SugarWorkshopKitchenRecipeCategory
    var servingCount: Int
    var preparationMinutes: Int
    var cookingMinutes: Int
    var notes: String
    var isFavorite: Bool
    var photoFileName: String
    var createdAt: Date
    var updatedAt: Date
    var ingredients: [SugarWorkshopStoredRecipeIngredientLine]
    var steps: [SugarWorkshopStoredPreparationStepLine]
}

struct SugarWorkshopStoredPantryIngredientEntry: Identifiable, Equatable {
    var id: UUID
    var name: String
    var category: SugarWorkshopPantryCategory
    var quantity: Double
    var unit: SugarWorkshopMeasurementUnit
    var lowStockThreshold: Double
    var purchaseDate: Date?
    var expirationDate: Date?
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    var isLowStock: Bool { quantity <= lowStockThreshold }
}

struct SugarWorkshopStoredShoppingListLine: Identifiable, Equatable {
    var id: UUID
    var name: String
    var category: SugarWorkshopPantryCategory
    var quantity: Double
    var unit: SugarWorkshopMeasurementUnit
    var isPurchased: Bool
    var sortIndex: Int
    var createdAt: Date
}

struct SugarWorkshopStoredShoppingListDocument: Identifiable, Equatable {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var createdAt: Date
    var updatedAt: Date
    var items: [SugarWorkshopStoredShoppingListLine]
}

struct SugarWorkshopStoredLevelProgressEntry: Identifiable, Equatable {
    var id: UUID
    var levelIdentifier: Int
    var bestScore: Int
    var bestStars: Int
    var timesCompleted: Int
    var cumulativeMoves: Int
    var createdAt: Date
    var updatedAt: Date
}

struct SugarWorkshopStoredFulfilledOrderEntry: Identifiable, Equatable {
    var id: UUID
    var orderIdentifier: String
    var levelIdentifier: Int
    var dessertIdentifier: String
    var createdAt: Date
}

struct SugarWorkshopStoredDessertUnlockEntry: Identifiable, Equatable {
    var id: UUID
    var dessertIdentifier: String
    var completionCount: Int
    var createdAt: Date
    var updatedAt: Date
}

struct SugarWorkshopStoredAchievementUnlockEntry: Identifiable, Equatable {
    var id: UUID
    var achievementIdentifier: String
    var createdAt: Date
}

struct SugarWorkshopStoredIngredientCollectionTally: Identifiable, Equatable {
    var id: UUID
    var ingredientRaw: String
    var collectedCount: Int
}

enum SugarWorkshopNumberParsing {
    static func finiteNonNegative(from text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard cleaned.isEmpty == false, let value = Double(cleaned), value.isFinite, value >= 0 else { return nil }
        return value
    }
}
