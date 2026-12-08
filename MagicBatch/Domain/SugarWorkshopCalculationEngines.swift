import Foundation

enum SugarWorkshopMeasurementConversion {
    static func convert(_ quantity: Double, from source: SugarWorkshopMeasurementUnit, to destination: SugarWorkshopMeasurementUnit) -> Double? {
        if source == destination { return quantity }
        switch (source, destination) {
        case (.grams, .kilograms): return quantity / 1000
        case (.kilograms, .grams): return quantity * 1000
        case (.milliliters, .liters): return quantity / 1000
        case (.liters, .milliliters): return quantity * 1000
        case (.teaspoons, .tablespoons): return quantity / 3
        case (.tablespoons, .teaspoons): return quantity * 3
        default: return nil
        }
    }
}

enum SugarWorkshopRecipeCalculator {
    static func adjustedQuantity(original: Double, originalServings: Int, desiredServings: Int) -> Double? {
        guard originalServings > 0, desiredServings > 0, original.isFinite, original >= 0, desiredServings < 10000 else { return nil }
        return original * Double(desiredServings) / Double(originalServings)
    }
}

enum SugarWorkshopPantryComparisonStatus: String, Equatable {
    case enough
    case missing
    case insufficient
    case incompatible
}

struct SugarWorkshopPantryComparison: Identifiable, Equatable {
    var id: String
    var name: String
    var required: Double
    var unit: SugarWorkshopMeasurementUnit
    var available: Double?
    var status: SugarWorkshopPantryComparisonStatus
}

enum SugarWorkshopInventoryEngine {
    static func compare(recipe: SugarWorkshopStoredKitchenRecipeDocument, pantry: [SugarWorkshopStoredPantryIngredientEntry], desiredServings: Int) -> [SugarWorkshopPantryComparison] {
        let servings = max(recipe.servingCount, 1)
        let desired = max(desiredServings, 1)
        return recipe.ingredients.map { ingredient in
            let required = SugarWorkshopRecipeCalculator.adjustedQuantity(
                original: ingredient.quantity,
                originalServings: servings,
                desiredServings: desired
            ) ?? ingredient.quantity
            return comparison(name: ingredient.name, identifier: ingredient.id.uuidString, required: required, unit: ingredient.unit, pantry: pantry)
        }
    }

    static func comparison(name: String, identifier: String, required: Double, unit: SugarWorkshopMeasurementUnit, pantry: [SugarWorkshopStoredPantryIngredientEntry]) -> SugarWorkshopPantryComparison {
        let matches = pantry.filter { namesMatch($0.name, name) }
        if matches.isEmpty {
            return SugarWorkshopPantryComparison(id: identifier, name: name, required: required, unit: unit, available: nil, status: .missing)
        }
        let compatible = matches.compactMap { SugarWorkshopMeasurementConversion.convert($0.quantity, from: $0.unit, to: unit) }
        if compatible.isEmpty {
            return SugarWorkshopPantryComparison(id: identifier, name: name, required: required, unit: unit, available: nil, status: .incompatible)
        }
        let total = compatible.reduce(0, +)
        let status: SugarWorkshopPantryComparisonStatus = total + 0.0001 >= required ? .enough : .insufficient
        return SugarWorkshopPantryComparison(id: identifier, name: name, required: required, unit: unit, available: total, status: status)
    }

    static func expirationBand(for date: Date?, now: Date = Date()) -> String {
        guard let date else { return "No date" }
        let calendar = Calendar.current
        let startNow = calendar.startOfDay(for: now)
        let startDate = calendar.startOfDay(for: date)
        if startDate < startNow { return "Expired" }
        let days = calendar.dateComponents([.day], from: startNow, to: startDate).day ?? 0
        if days <= 3 { return "Within three days" }
        if days <= 7 { return "Within a week" }
        return "Later"
    }

    static func namesMatch(_ lhs: String, _ rhs: String) -> Bool {
        lhs.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(rhs.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
    }
}

struct SugarWorkshopShoppingRequest: Equatable {
    var recipe: SugarWorkshopStoredKitchenRecipeDocument
    var desiredServings: Int
}

enum SugarWorkshopShoppingListEngine {
    static func proposedItems(from requests: [SugarWorkshopShoppingRequest], pantry: [SugarWorkshopStoredPantryIngredientEntry], excludingPantry: Bool) -> [SugarWorkshopStoredShoppingListLine] {
        struct SugarWorkshopMergedShoppingQuantityDraft {
            var name: String
            var category: SugarWorkshopPantryCategory
            var quantity: Double
            var unit: SugarWorkshopMeasurementUnit
        }
        var buckets: [String: SugarWorkshopMergedShoppingQuantityDraft] = [:]
        for request in requests {
            let baseServings = max(request.recipe.servingCount, 1)
            let desired = max(request.desiredServings, 1)
            for ingredient in request.recipe.ingredients {
                guard let scaled = SugarWorkshopRecipeCalculator.adjustedQuantity(original: ingredient.quantity, originalServings: baseServings, desiredServings: desired) else { continue }
                var needed = scaled
                if excludingPantry, let available = compatibleTotal(name: ingredient.name, unit: ingredient.unit, pantry: pantry) {
                    if available >= needed { continue }
                    needed -= available
                }
                let key = "\(normalized(ingredient.name))|\(ingredient.unit.rawValue)"
                if var existing = buckets[key] {
                    existing.quantity += needed
                    buckets[key] = existing
                } else {
                    let category = pantry.first { SugarWorkshopInventoryEngine.namesMatch($0.name, ingredient.name) }?.category ?? .other
                    buckets[key] = SugarWorkshopMergedShoppingQuantityDraft(name: ingredient.name.trimmingCharacters(in: .whitespacesAndNewlines), category: category, quantity: needed, unit: ingredient.unit)
                }
            }
        }
        return buckets.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }.enumerated().map { offset, bucket in
            SugarWorkshopStoredShoppingListLine(
                id: UUID(),
                name: bucket.name,
                category: bucket.category,
                quantity: bucket.quantity,
                unit: bucket.unit,
                isPurchased: false,
                sortIndex: offset,
                createdAt: Date()
            )
        }
    }

    static func shareText(for list: SugarWorkshopStoredShoppingListDocument) -> String {
        var lines = [list.title]
        let groups = Dictionary(grouping: list.items, by: \.category)
        for category in SugarWorkshopPantryCategory.allCases {
            guard let items = groups[category], items.isEmpty == false else { continue }
            lines.append(category.title)
            for item in items.sorted(by: { $0.sortIndex < $1.sortIndex }) {
                let mark = item.isPurchased ? "done" : "need"
                lines.append("\(mark) \(formatted(item.quantity)) \(item.unit.title) \(item.name)")
            }
        }
        return lines.joined(separator: "\n")
    }

    static func formatted(_ value: Double) -> String {
        if value.isFinite == false { return "0" }
        if abs(value.rounded() - value) < 0.001 { return String(Int(value.rounded())) }
        return String(format: "%.2f", value)
    }

    private static func compatibleTotal(name: String, unit: SugarWorkshopMeasurementUnit, pantry: [SugarWorkshopStoredPantryIngredientEntry]) -> Double? {
        let converted = pantry.filter { SugarWorkshopInventoryEngine.namesMatch($0.name, name) }.compactMap {
            SugarWorkshopMeasurementConversion.convert($0.quantity, from: $0.unit, to: unit)
        }
        guard converted.isEmpty == false else { return nil }
        return converted.reduce(0, +)
    }

    private static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

enum SugarWorkshopProgressEngine {
    static func facts(
        levels: [SugarWorkshopStoredLevelProgressEntry],
        orders: [SugarWorkshopStoredFulfilledOrderEntry],
        desserts: [SugarWorkshopStoredDessertUnlockEntry],
        recipes: [SugarWorkshopStoredKitchenRecipeDocument],
        pantry: [SugarWorkshopStoredPantryIngredientEntry],
        lists: [SugarWorkshopStoredShoppingListDocument],
        generousMoveWin: Bool
    ) -> SugarWorkshopProgressFacts {
        let completed = levels.filter { $0.timesCompleted > 0 }
        let stars = levels.reduce(0) { $0 + $1.bestStars }
        let moves = completed.reduce(0) { $0 + $1.cumulativeMoves }
        let average = completed.isEmpty ? nil : Double(moves) / Double(completed.count)
        var chapterClears = 0
        for chapter in 1...6 {
            let start = (chapter - 1) * 10 + 1
            let cleared = (start..<(start + 10)).filter { identifier in
                levels.contains { $0.levelIdentifier == identifier && $0.bestStars > 0 }
            }.count
            if cleared == 10 { chapterClears += 1 }
        }
        let best = levels.map(\.bestScore).max() ?? 0
        return SugarWorkshopProgressFacts(
            completedLevels: completed.count,
            totalStars: stars,
            completedOrders: orders.count,
            bestScore: best,
            averageMoves: average,
            chapterClears: chapterClears,
            unlockedDesserts: desserts.count,
            savedRecipes: recipes.count,
            favoriteRecipes: recipes.filter(\.isFavorite).count,
            pantryCount: pantry.count,
            completedShoppingLists: lists.filter(\.isCompleted).count,
            hasThreeStarLevel: levels.contains { $0.bestStars >= 3 },
            generousMoveWin: generousMoveWin
        )
    }

    static func isLevelUnlocked(identifier: Int, levels: [SugarWorkshopStoredLevelProgressEntry]) -> Bool {
        guard identifier >= 1, identifier <= 60 else { return false }
        let chapter = (identifier - 1) / 10 + 1
        let index = (identifier - 1) % 10 + 1
        if chapter > 1 {
            let previousStart = (chapter - 2) * 10 + 1
            let cleared = (previousStart..<(previousStart + 10)).filter { id in
                levels.contains { $0.levelIdentifier == id && $0.bestStars > 0 }
            }.count
            if cleared < 7 { return false }
        }
        if index == 1 { return true }
        return levels.contains { $0.levelIdentifier == identifier - 1 && $0.bestStars > 0 }
    }

    static func nextPlayableIdentifier(levels: [SugarWorkshopStoredLevelProgressEntry]) -> Int {
        for identifier in 1...60 where isLevelUnlocked(identifier: identifier, levels: levels) {
            let cleared = levels.contains { $0.levelIdentifier == identifier && $0.bestStars > 0 }
            if cleared == false { return identifier }
        }
        return 60
    }
}

enum SugarWorkshopSnapshotCoder {
    static func encode(_ snapshot: SugarWorkshopGameSnapshot) throws -> String {
        let data = try JSONEncoder().encode(snapshot)
        guard let text = String(data: data, encoding: .utf8) else {
            throw SugarWorkshopPersistenceFailure.unreadableSnapshot
        }
        return text
    }

    static func decode(_ text: String) throws -> SugarWorkshopGameSnapshot {
        guard let data = text.data(using: .utf8) else {
            throw SugarWorkshopPersistenceFailure.unreadableSnapshot
        }
        return try JSONDecoder().decode(SugarWorkshopGameSnapshot.self, from: data)
    }
}

enum SugarWorkshopPersistenceFailure: LocalizedError {
    case missingEntity
    case saveFailed
    case unreadableSnapshot
    case photoFailed

    var errorDescription: String? {
        switch self {
        case .photoFailed:
            return "The photo could not be stored."
        case .missingEntity, .saveFailed, .unreadableSnapshot:
            return "The workshop could not save this change."
        }
    }
}
