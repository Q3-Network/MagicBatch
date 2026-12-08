import Foundation

enum SugarWorkshopSlideDirection: String, Codable {
    case up
    case down
    case left
    case right

    var columnDelta: Int {
        switch self {
        case .left: return -1
        case .right: return 1
        case .up, .down: return 0
        }
    }

    var rowDelta: Int {
        switch self {
        case .up: return -1
        case .down: return 1
        case .left, .right: return 0
        }
    }

    var marker: String {
        switch self {
        case .up: return "↑"
        case .down: return "↓"
        case .left: return "←"
        case .right: return "→"
        }
    }
}

enum SugarWorkshopMechanicTopic: String, Codable, CaseIterable, Identifiable {
    case wrappedCandy
    case chocolateBlock
    case diagonalLink
    case doubleOrder
    case frozenIngredient
    case conveyorCell
    case wildcardIngredient
    case ingredientTransformation

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wrappedCandy: return "Wrapped candy"
        case .chocolateBlock: return "Chocolate blocks"
        case .diagonalLink: return "Diagonal links"
        case .doubleOrder: return "Complete the orders"
        case .frozenIngredient: return "Frozen ingredients"
        case .conveyorCell: return "Conveyor cells"
        case .wildcardIngredient: return "Wildcard"
        case .ingredientTransformation: return "Transformation"
        }
    }

    var explanation: String {
        switch self {
        case .wrappedCandy:
            return "Wrapped candy needs two successful chains before it can be collected. Trace a real order through it to loosen the wrap. Nothing in that chain is collected on the first pass."
        case .chocolateBlock:
            return "Chocolate blocks occupy cells. Finish a chain beside a block to lower its durability. When durability reaches zero the cell opens."
        case .diagonalLink:
            return "Diagonal links are allowed here. A chain may turn through corners as well as straight lines."
        case .doubleOrder:
            return "Complete each dessert order in turn. Each chain advances the current order; finish them all before you run out of moves."
        case .frozenIngredient:
            return "Ice locks an ingredient. A valid chain that includes it cracks one layer and does not collect anything in that chain."
        case .conveyorCell:
            return "After a successful chain, a conveyor cell slides its ingredient one step in the marked direction."
        case .wildcardIngredient:
            return "A wildcard can stand in for one required ingredient in a single chain."
        case .ingredientTransformation:
            return "A marked cell changes the ingredient sitting on it after a chain touches that cell."
        }
    }

    var preferenceKey: String {
        switch self {
        case .wrappedCandy: return "sugarWorkshopMechanicCoachWrappedSeen"
        case .chocolateBlock: return "sugarWorkshopMechanicCoachChocolateSeen"
        case .diagonalLink: return "sugarWorkshopMechanicCoachDiagonalSeen"
        case .doubleOrder: return "sugarWorkshopMechanicCoachDoubleSeen"
        case .frozenIngredient: return "sugarWorkshopMechanicCoachFrozenSeen"
        case .conveyorCell: return "sugarWorkshopMechanicCoachConveyorSeen"
        case .wildcardIngredient: return "sugarWorkshopMechanicCoachWildcardSeen"
        case .ingredientTransformation: return "sugarWorkshopMechanicCoachTransformSeen"
        }
    }
}

enum SugarWorkshopMatchStatus: String, Codable {
    case playing
    case won
    case lost
}

struct SugarWorkshopIngredientPayload: Codable, Equatable {
    var token: UUID
    var kind: SugarWorkshopKitchenIngredientIdentity
    var iceLayers: Int
    var wrapLayers: Int
    var isWildcard: Bool

    var isLocked: Bool { iceLayers > 0 || wrapLayers > 1 }
}

struct SugarWorkshopMatchBoardCellCondition: Codable, Equatable {
    var payload: SugarWorkshopIngredientPayload?
    var chocolateDurability: Int
    var conveyorDirection: SugarWorkshopSlideDirection?
    var transformationTarget: SugarWorkshopKitchenIngredientIdentity?

    var isChocolateBlock: Bool { chocolateDurability > 0 && payload == nil }

    static func open() -> SugarWorkshopMatchBoardCellCondition {
        SugarWorkshopMatchBoardCellCondition(payload: nil, chocolateDurability: 0, conveyorDirection: nil, transformationTarget: nil)
    }
}

struct SugarWorkshopOrderBlueprint: Equatable {
    var identifier: String
    var title: String
    var sequence: [SugarWorkshopKitchenIngredientIdentity]
    var dessertIdentifier: String
    var dessertName: String
    var dessertCategory: SugarWorkshopFictionalDessertCategory
}

struct SugarWorkshopActiveDessertOrderProgress: Codable, Equatable, Identifiable {
    var identifier: String
    var title: String
    var sequence: [SugarWorkshopKitchenIngredientIdentity]
    var dessertIdentifier: String
    var progressIndex: Int
    var isFulfilled: Bool

    var id: String { identifier }

    var remaining: [SugarWorkshopKitchenIngredientIdentity] {
        guard progressIndex < sequence.count else { return [] }
        return Array(sequence[progressIndex...])
    }
}

struct SugarWorkshopLevelConfiguration: Equatable, Identifiable {
    var identifier: Int
    var chapterIndex: Int
    var indexInChapter: Int
    var chapterTitle: String
    var width: Int
    var height: Int
    var ingredientPool: [SugarWorkshopKitchenIngredientIdentity]
    var orders: [SugarWorkshopOrderBlueprint]
    var moveLimit: Int
    var allowsDiagonal: Bool
    var chocolateCount: Int
    var chocolateDurability: Int
    var frozenCount: Int
    var wrappedCount: Int
    var wildcardCount: Int
    var conveyorCount: Int
    var conveyorDirection: SugarWorkshopSlideDirection
    var transformationCount: Int
    var threeStarMaxMoves: Int
    var twoStarMaxMoves: Int
    var coachTopic: SugarWorkshopMechanicTopic?
    var seed: UInt64

    var id: Int { identifier }

    var boardLabel: String { "\(width) by \(height)" }
}

struct SugarWorkshopGameSnapshot: Codable, Equatable {
    var schemaVersion: Int
    var levelIdentifier: Int
    var width: Int
    var height: Int
    var cells: [SugarWorkshopMatchBoardCellCondition]
    var orders: [SugarWorkshopActiveDessertOrderProgress]
    var movesRemaining: Int
    var moveLimit: Int
    var score: Int
    var allowsDiagonal: Bool
    var ingredientPool: [SugarWorkshopKitchenIngredientIdentity]
    var status: SugarWorkshopMatchStatus
    var collectedKindCounts: [String: Int]
    var randomState: UInt64
    var resolutionSerial: Int
    var threeStarMaxMoves: Int
    var twoStarMaxMoves: Int
    var hintsRemaining: Int? = nil
}

struct SugarWorkshopCommitResult: Equatable {
    var snapshot: SugarWorkshopGameSnapshot
    var fulfilledDessertIdentifiers: [String]
    var didRearrange: Bool
}

enum SugarWorkshopTouchEffect: Equatable {
    case unchanged
    case updated([Int])
    case rejected
}

enum SugarWorkshopChainReadiness: Equatable {
    case empty
    case ready
    case needsMoreCells
    case noMatchingOrder
}

struct SugarWorkshopMatchOutcome: Equatable {
    var levelIdentifier: Int
    var score: Int
    var stars: Int
    var movesUsed: Int
    var movesRemaining: Int
    var won: Bool
    var dessertIdentifiers: [String]
    var collectedKindCounts: [String: Int]
}

struct SugarWorkshopDessertDefinition: Identifiable, Equatable {
    var identifier: String
    var name: String
    var category: SugarWorkshopFictionalDessertCategory
    var sequence: [SugarWorkshopKitchenIngredientIdentity]
    var levelIdentifier: Int
    var assetCatalogName: String
    var emojiFallback: String
    var id: String { identifier }
}

enum SugarWorkshopChapterLibrary {
    static func title(for chapter: Int) -> String {
        switch chapter {
        case 1: return "Fruit Garden"
        case 2: return "Candy Street"
        case 3: return "Chocolate Factory"
        case 4: return "Berry Valley"
        case 5: return "Frozen Desserts"
        default: return "Dessert Kingdom"
        }
    }

    static func artworkName(for chapter: Int) -> String {
        switch chapter {
        case 1: return "Fruit Garden"
        case 2, 3: return "Candy Kitchen"
        case 4: return "Berry Orchard"
        default: return "Dessert Kingdom"
        }
    }

    static func blurb(for chapter: Int) -> String {
        switch chapter {
        case 1: return "Short fruit chains on a calm board."
        case 2: return "Sweets arrive, and some candy is wrapped."
        case 3: return "Chocolate blocks crowd the factory floor."
        case 4: return "Diagonal links and twin orders."
        case 5: return "Ice, conveyors, and colder treats."
        default: return "Every mechanic, on a wide board."
        }
    }
}
