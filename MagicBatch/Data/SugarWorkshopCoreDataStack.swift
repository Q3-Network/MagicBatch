import CoreData
import Foundation

enum SugarWorkshopEntityName {
    static let levelProgress = "SugarWorkshopLevelProgress"
    static let activeMatch = "SugarWorkshopActiveMatch"
    static let fulfilledOrder = "SugarWorkshopFulfilledOrder"
    static let dessertUnlock = "SugarWorkshopDessertUnlock"
    static let achievementUnlock = "SugarWorkshopAchievementUnlock"
    static let ingredientTally = "SugarWorkshopIngredientTally"
    static let recipe = "SugarWorkshopRecipe"
    static let recipeIngredient = "SugarWorkshopRecipeIngredient"
    static let preparationStep = "SugarWorkshopPreparationStep"
    static let pantryItem = "SugarWorkshopPantryItem"
    static let shoppingList = "SugarWorkshopShoppingList"
    static let shoppingItem = "SugarWorkshopShoppingItem"

    static let all = [
        levelProgress, activeMatch, fulfilledOrder, dessertUnlock, achievementUnlock, ingredientTally,
        recipe, recipeIngredient, preparationStep, pantryItem, shoppingList, shoppingItem
    ]
}

enum SugarWorkshopRecordKey {
    static let identifier = "identifier"
    static let createdAt = "createdAt"
    static let updatedAt = "updatedAt"
    static let levelIdentifier = "levelIdentifier"
    static let bestScore = "bestScore"
    static let bestStars = "bestStars"
    static let timesCompleted = "timesCompleted"
    static let cumulativeMoves = "cumulativeMoves"
    static let snapshotJSON = "snapshotJSON"
    static let orderIdentifier = "orderIdentifier"
    static let dessertIdentifier = "dessertIdentifier"
    static let completionCount = "completionCount"
    static let achievementIdentifier = "achievementIdentifier"
    static let ingredientRaw = "ingredientRaw"
    static let collectedCount = "collectedCount"
    static let name = "name"
    static let categoryRaw = "categoryRaw"
    static let servingCount = "servingCount"
    static let preparationMinutes = "preparationMinutes"
    static let cookingMinutes = "cookingMinutes"
    static let notes = "notes"
    static let isFavorite = "isFavorite"
    static let photoFileName = "photoFileName"
    static let quantity = "quantity"
    static let unitRaw = "unitRaw"
    static let sortIndex = "sortIndex"
    static let instructionText = "instructionText"
    static let lowStockThreshold = "lowStockThreshold"
    static let purchaseDate = "purchaseDate"
    static let expirationDate = "expirationDate"
    static let title = "title"
    static let isCompleted = "isCompleted"
    static let isPurchased = "isPurchased"
    static let ingredients = "ingredients"
    static let steps = "steps"
    static let items = "items"
    static let recipe = "recipe"
    static let shoppingList = "shoppingList"
}

enum SugarWorkshopManagedModelFactory {
    static func makeModel() -> NSManagedObjectModel {
        let levelProgress = entity(SugarWorkshopEntityName.levelProgress, levelAttributes())
        let activeMatch = entity(SugarWorkshopEntityName.activeMatch, [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.snapshotJSON, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.updatedAt, .dateAttributeType)
        ])
        let fulfilledOrder = entity(SugarWorkshopEntityName.fulfilledOrder, [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.orderIdentifier, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.levelIdentifier, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.dessertIdentifier, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType)
        ])
        let dessertUnlock = entity(SugarWorkshopEntityName.dessertUnlock, [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.dessertIdentifier, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.completionCount, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.updatedAt, .dateAttributeType)
        ])
        let achievement = entity(SugarWorkshopEntityName.achievementUnlock, [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.achievementIdentifier, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType)
        ])
        let tally = entity(SugarWorkshopEntityName.ingredientTally, [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.ingredientRaw, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.collectedCount, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.updatedAt, .dateAttributeType)
        ])
        let recipe = entity(SugarWorkshopEntityName.recipe, recipeAttributes())
        let ingredient = entity(SugarWorkshopEntityName.recipeIngredient, ingredientAttributes())
        let step = entity(SugarWorkshopEntityName.preparationStep, stepAttributes())
        let pantry = entity(SugarWorkshopEntityName.pantryItem, pantryAttributes())
        let list = entity(SugarWorkshopEntityName.shoppingList, listAttributes())
        let item = entity(SugarWorkshopEntityName.shoppingItem, shoppingItemAttributes())
        link(recipe, SugarWorkshopRecordKey.ingredients, toMany: true, rule: .cascadeDeleteRule, to: ingredient, SugarWorkshopRecordKey.recipe, toMany: false, rule: .nullifyDeleteRule)
        link(recipe, SugarWorkshopRecordKey.steps, toMany: true, rule: .cascadeDeleteRule, to: step, SugarWorkshopRecordKey.recipe, toMany: false, rule: .nullifyDeleteRule)
        link(list, SugarWorkshopRecordKey.items, toMany: true, rule: .cascadeDeleteRule, to: item, SugarWorkshopRecordKey.shoppingList, toMany: false, rule: .nullifyDeleteRule)
        let model = NSManagedObjectModel()
        model.entities = [levelProgress, activeMatch, fulfilledOrder, dessertUnlock, achievement, tally, recipe, ingredient, step, pantry, list, item]
        return model
    }

    private static func levelAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.levelIdentifier, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.bestScore, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.bestStars, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.timesCompleted, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.cumulativeMoves, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.updatedAt, .dateAttributeType)
        ]
    }

    private static func recipeAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.name, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.categoryRaw, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.servingCount, .integer32AttributeType, optional: false, defaultValue: 1),
            attribute(SugarWorkshopRecordKey.preparationMinutes, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.cookingMinutes, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.notes, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.isFavorite, .booleanAttributeType, optional: false, defaultValue: false),
            attribute(SugarWorkshopRecordKey.photoFileName, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.updatedAt, .dateAttributeType)
        ]
    }

    private static func ingredientAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.name, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.quantity, .doubleAttributeType, optional: false, defaultValue: 0.0),
            attribute(SugarWorkshopRecordKey.unitRaw, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.sortIndex, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType)
        ]
    }

    private static func stepAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.instructionText, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.sortIndex, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType)
        ]
    }

    private static func pantryAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.name, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.categoryRaw, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.quantity, .doubleAttributeType, optional: false, defaultValue: 0.0),
            attribute(SugarWorkshopRecordKey.unitRaw, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.lowStockThreshold, .doubleAttributeType, optional: false, defaultValue: 0.0),
            attribute(SugarWorkshopRecordKey.purchaseDate, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.expirationDate, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.notes, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.updatedAt, .dateAttributeType)
        ]
    }

    private static func listAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.title, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.isCompleted, .booleanAttributeType, optional: false, defaultValue: false),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopRecordKey.updatedAt, .dateAttributeType)
        ]
    }

    private static func shoppingItemAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopRecordKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopRecordKey.name, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.categoryRaw, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.quantity, .doubleAttributeType, optional: false, defaultValue: 0.0),
            attribute(SugarWorkshopRecordKey.unitRaw, .stringAttributeType),
            attribute(SugarWorkshopRecordKey.isPurchased, .booleanAttributeType, optional: false, defaultValue: false),
            attribute(SugarWorkshopRecordKey.sortIndex, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopRecordKey.createdAt, .dateAttributeType)
        ]
    }

    private static func entity(_ name: String, _ attributes: [NSAttributeDescription]) -> NSEntityDescription {
        let entity = NSEntityDescription()
        entity.name = name
        entity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)
        entity.properties = attributes
        return entity
    }

    private static func attribute(_ name: String, _ type: NSAttributeType, optional: Bool = true, defaultValue: Any? = nil) -> NSAttributeDescription {
        let description = NSAttributeDescription()
        description.name = name
        description.attributeType = type
        description.isOptional = optional
        if let defaultValue {
            description.defaultValue = defaultValue
        }
        return description
    }

    private static func link(
        _ source: NSEntityDescription,
        _ sourceName: String,
        toMany sourceToMany: Bool,
        rule sourceRule: NSDeleteRule,
        to destination: NSEntityDescription,
        _ destinationName: String,
        toMany destinationToMany: Bool,
        rule destinationRule: NSDeleteRule
    ) {
        let forward = NSRelationshipDescription()
        forward.name = sourceName
        forward.destinationEntity = destination
        forward.isOptional = true
        forward.minCount = 0
        forward.maxCount = sourceToMany ? 0 : 1
        forward.deleteRule = sourceRule
        let inverse = NSRelationshipDescription()
        inverse.name = destinationName
        inverse.destinationEntity = source
        inverse.isOptional = true
        inverse.minCount = 0
        inverse.maxCount = destinationToMany ? 0 : 1
        inverse.deleteRule = destinationRule
        forward.inverseRelationship = inverse
        inverse.inverseRelationship = forward
        source.properties += [forward]
        destination.properties += [inverse]
    }
}

final class SugarWorkshopCoreDataStack {
    let container: NSPersistentContainer

    var viewContext: NSManagedObjectContext { container.viewContext }

    init() throws {
        container = NSPersistentContainer(name: "SugarWorkshop", managedObjectModel: SugarWorkshopManagedModelFactory.makeModel())
        let description = NSPersistentStoreDescription(url: try Self.storeURL())
        description.shouldMigrateStoreAutomatically = true
        description.shouldInferMappingModelAutomatically = true
        container.persistentStoreDescriptions = [description]
        var loadError: Error?
        container.loadPersistentStores { _, error in
            loadError = error
        }
        if loadError != nil {
            throw SugarWorkshopPersistenceFailure.saveFailed
        }
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    func save() throws {
        let context = viewContext
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            throw SugarWorkshopPersistenceFailure.saveFailed
        }
    }

    func deleteEverything() throws {
        for name in SugarWorkshopEntityName.all {
            let fetch = NSFetchRequest<NSFetchRequestResult>(entityName: name)
            let request = NSBatchDeleteRequest(fetchRequest: fetch)
            _ = try viewContext.execute(request)
        }
        viewContext.reset()
    }

    private static func storeURL() throws -> URL {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let folder = base.appendingPathComponent("SugarWorkshopStore", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("SugarWorkshopProgress.sqlite")
    }
}
