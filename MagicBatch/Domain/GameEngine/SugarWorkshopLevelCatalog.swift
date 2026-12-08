import Foundation

enum SugarWorkshopLevelCatalog {
    private static var cachedConfigurations: [SugarWorkshopLevelConfiguration] = []

    @MainActor
    static var configurations: [SugarWorkshopLevelConfiguration] {
        if cachedConfigurations.isEmpty {
            cachedConfigurations = (1...60).map(makeConfiguration)
        }
        return cachedConfigurations
    }

    static func configuration(for identifier: Int) -> SugarWorkshopLevelConfiguration? {
        guard identifier >= 1, identifier <= configurations.count else { return nil }
        return configurations[identifier - 1]
    }

    static var desserts: [SugarWorkshopDessertDefinition] {
        configurations.flatMap { configuration in
            configuration.orders.map { order in
                SugarWorkshopDessertDefinition(
                    identifier: order.dessertIdentifier,
                    name: order.dessertName,
                    category: order.dessertCategory,
                    sequence: order.sequence,
                    levelIdentifier: configuration.identifier,
                    assetCatalogName: order.dessertCategory.assetCatalogName,
                    emojiFallback: order.dessertCategory.emojiFallback
                )
            }
        }
    }

    private static func makeConfiguration(identifier: Int) -> SugarWorkshopLevelConfiguration {
        let chapter = (identifier - 1) / 10 + 1
        let step = (identifier - 1) % 10 + 1
        let side = boardSide(chapter: chapter, step: step)
        let pool = ingredientPool(chapter: chapter, step: step)
        let count = orderCount(chapter: chapter, step: step)
        let length = sequenceLength(chapter: chapter, step: step)
        var orders: [SugarWorkshopOrderBlueprint] = []
        for index in 0..<count {
            var sequence = sequence(pool: pool, length: length, salt: identifier * 7 + index * 3)
            if let previous = orders.last, Array(sequence.prefix(2)) == Array(previous.sequence.prefix(2)) {
                sequence = rotateDistinct(sequence, pool: pool)
            }
            let category = dessertCategory(chapter: chapter, orderIndex: index)
            let name = dessertName(sequence: sequence, category: category, salt: identifier + index)
            orders.append(
                SugarWorkshopOrderBlueprint(
                    identifier: "order\(identifier)x\(index)",
                    title: name,
                    sequence: sequence,
                    dessertIdentifier: "dessert\(identifier)x\(index)",
                    dessertName: name,
                    dessertCategory: category
                )
            )
        }
        let frozen = frozenCount(chapter: chapter, step: step)
        let wrapped = wrappedCount(chapter: chapter, step: step)
        let optimal = count + frozen + wrapped
        let slack = chapter == 1 ? 4 : 3
        return SugarWorkshopLevelConfiguration(
            identifier: identifier,
            chapterIndex: chapter,
            indexInChapter: step,
            chapterTitle: SugarWorkshopChapterLibrary.title(for: chapter),
            width: side,
            height: side,
            ingredientPool: pool,
            orders: orders,
            moveLimit: optimal + slack,
            allowsDiagonal: chapter >= 4,
            chocolateCount: chocolateCount(chapter: chapter, step: step),
            chocolateDurability: chapter >= 6 ? 2 : 1,
            frozenCount: frozen,
            wrappedCount: wrapped,
            wildcardCount: chapter == 6 && step >= 2 ? 1 : 0,
            conveyorCount: conveyorCount(chapter: chapter, step: step),
            conveyorDirection: step.isMultiple(of: 2) ? .right : .down,
            transformationCount: chapter == 6 && step >= 5 ? 2 : 0,
            threeStarMaxMoves: optimal,
            twoStarMaxMoves: optimal + 2,
            coachTopic: coachTopic(chapter: chapter, step: step),
            seed: UInt64(identifier) * 9973 + 41
        )
    }

    private static func boardSide(chapter: Int, step: Int) -> Int {
        switch chapter {
        case 1: return 5
        case 2: return step < 6 ? 5 : 6
        case 3, 4: return 6
        case 5: return step < 5 ? 6 : 7
        default: return 7
        }
    }

    private static func orderCount(chapter: Int, step: Int) -> Int {
        if chapter >= 4 { return 2 }
        if chapter == 3 && step >= 5 { return 2 }
        return 1
    }

    private static func sequenceLength(chapter: Int, step: Int) -> Int {
        switch chapter {
        case 1: return 3
        case 2: return step < 5 ? 3 : 4
        case 3: return 4
        case 4: return step < 7 ? 4 : 5
        case 5: return 4
        default: return step < 5 ? 4 : 5
        }
    }

    private static func chocolateCount(chapter: Int, step: Int) -> Int {
        switch chapter {
        case 3: return 2 + step / 4
        case 6: return 3 + step / 5
        default: return 0
        }
    }

    private static func frozenCount(chapter: Int, step: Int) -> Int {
        if chapter == 5 { return 1 + step / 5 }
        if chapter == 6 { return 2 }
        return 0
    }

    private static func wrappedCount(chapter: Int, step: Int) -> Int {
        if chapter == 2 && step >= 2 { return step > 6 ? 2 : 1 }
        if chapter == 3 || chapter >= 6 { return 1 }
        return 0
    }

    private static func conveyorCount(chapter: Int, step: Int) -> Int {
        if chapter == 5 && step >= 6 { return 3 }
        if chapter == 6 { return 3 }
        return 0
    }

    private static func coachTopic(chapter: Int, step: Int) -> SugarWorkshopMechanicTopic? {
        if chapter == 2 && step == 2 { return .wrappedCandy }
        if chapter == 3 && step == 1 { return .chocolateBlock }
        if chapter == 3 && step == 5 { return .doubleOrder }
        if chapter == 4 && step == 1 { return .diagonalLink }
        if chapter == 5 && step == 1 { return .frozenIngredient }
        if chapter == 5 && step == 6 { return .conveyorCell }
        if chapter == 6 && step == 2 { return .wildcardIngredient }
        if chapter == 6 && step == 5 { return .ingredientTransformation }
        return nil
    }

    private static func ingredientPool(chapter: Int, step: Int) -> [SugarWorkshopKitchenIngredientIdentity] {
        switch chapter {
        case 1:
            var pool: [SugarWorkshopKitchenIngredientIdentity] = [.strawberry, .cherry, .blueberry, .cream]
            if step > 3 { pool.append(.lemon) }
            if step > 6 { pool.append(.peach) }
            if step > 8 { pool.append(.orange) }
            return pool
        case 2:
            var pool: [SugarWorkshopKitchenIngredientIdentity] = [.candy, .lollipop, .chocolate, .cookie, .strawberry, .cream]
            if step > 4 { pool.append(.caramel) }
            if step > 7 { pool.append(.marshmallow) }
            return pool
        case 3:
            return [.chocolate, .caramel, .cookie, .candy, .cream, .honey, .strawberry, .nuts]
        case 4:
            var pool: [SugarWorkshopKitchenIngredientIdentity] = [.strawberry, .blueberry, .raspberry, .cherry, .cream, .honey]
            if step > 3 { pool.append(.grapes) }
            if step > 6 { pool.append(.mint) }
            return pool
        case 5:
            return [.cream, .vanilla, .mint, .blueberry, .chocolate, .honey, .coconut, .kiwi]
        default:
            return [.strawberry, .pineapple, .kiwi, .chocolate, .cream, .blueberry, .caramel, .honey, .mint, .vanilla, .coconut, .nuts, .cookie, .candy, .peach, .lollipop]
        }
    }

    private static func sequence(pool: [SugarWorkshopKitchenIngredientIdentity], length: Int, salt: Int) -> [SugarWorkshopKitchenIngredientIdentity] {
        guard pool.isEmpty == false else { return Array(repeating: .strawberry, count: max(length, 1)) }
        var result: [SugarWorkshopKitchenIngredientIdentity] = []
        for offset in 0..<length {
            result.append(pool[(salt + offset * 2 + 1) % pool.count])
        }
        if result.allSatisfy({ $0 == result[0] }), let alternate = pool.first(where: { $0 != result[0] }), result.isEmpty == false {
            result[result.count - 1] = alternate
        }
        return result
    }

    private static func rotateDistinct(_ sequence: [SugarWorkshopKitchenIngredientIdentity], pool: [SugarWorkshopKitchenIngredientIdentity]) -> [SugarWorkshopKitchenIngredientIdentity] {
        guard sequence.isEmpty == false else { return sequence }
        var copy = sequence
        if let alternate = pool.first(where: { $0 != copy[0] }) {
            copy[0] = alternate
        }
        return copy
    }

    private static func dessertCategory(chapter: Int, orderIndex: Int) -> SugarWorkshopFictionalDessertCategory {
        let pairs: [(SugarWorkshopFictionalDessertCategory, SugarWorkshopFictionalDessertCategory)] = [
            (.fruitDesserts, .cupcakes),
            (.candy, .cookies),
            (.chocolateDesserts, .cakes),
            (.berryDesserts, .fruitDesserts),
            (.iceCream, .cookies),
            (.cakes, .cupcakes)
        ]
        let pair = pairs[min(max(chapter - 1, 0), pairs.count - 1)]
        return orderIndex == 0 ? pair.0 : pair.1
    }

    private static func dessertName(sequence: [SugarWorkshopKitchenIngredientIdentity], category: SugarWorkshopFictionalDessertCategory, salt: Int) -> String {
        let adjectives = ["Golden", "Velvet", "Sunny", "Silky", "Royal", "Amber", "Cloud", "Crisp", "Bloom", "Honeyed"]
        let lead = sequence.first?.displayName ?? "Garden"
        let second = sequence.dropFirst().first?.displayName
        let adjective = adjectives[abs(salt) % adjectives.count]
        if let second {
            return "\(adjective) \(lead) \(second) \(category.formName)"
        }
        return "\(adjective) \(lead) \(category.formName)"
    }
}
