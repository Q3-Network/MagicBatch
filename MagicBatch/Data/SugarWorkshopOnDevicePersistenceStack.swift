import CoreData
import Foundation

enum SugarWorkshopPersistenceCatalogName {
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

enum SugarWorkshopPersistenceAttributeKey {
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

enum SugarWorkshopOnDeviceSchemaFactory {
    static func makeModel() -> NSManagedObjectModel {
        let levelProgress = entity(SugarWorkshopPersistenceCatalogName.levelProgress, levelAttributes())
        let activeMatch = entity(SugarWorkshopPersistenceCatalogName.activeMatch, [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.snapshotJSON, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.updatedAt, .dateAttributeType)
        ])
        let fulfilledOrder = entity(SugarWorkshopPersistenceCatalogName.fulfilledOrder, [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.orderIdentifier, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.levelIdentifier, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.dessertIdentifier, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType)
        ])
        let dessertUnlock = entity(SugarWorkshopPersistenceCatalogName.dessertUnlock, [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.dessertIdentifier, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.completionCount, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.updatedAt, .dateAttributeType)
        ])
        let achievement = entity(SugarWorkshopPersistenceCatalogName.achievementUnlock, [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.achievementIdentifier, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType)
        ])
        let tally = entity(SugarWorkshopPersistenceCatalogName.ingredientTally, [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.ingredientRaw, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.collectedCount, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.updatedAt, .dateAttributeType)
        ])
        let recipe = entity(SugarWorkshopPersistenceCatalogName.recipe, recipeAttributes())
        let ingredient = entity(SugarWorkshopPersistenceCatalogName.recipeIngredient, ingredientAttributes())
        let step = entity(SugarWorkshopPersistenceCatalogName.preparationStep, stepAttributes())
        let pantry = entity(SugarWorkshopPersistenceCatalogName.pantryItem, pantryAttributes())
        let list = entity(SugarWorkshopPersistenceCatalogName.shoppingList, listAttributes())
        let item = entity(SugarWorkshopPersistenceCatalogName.shoppingItem, shoppingItemAttributes())
        link(recipe, SugarWorkshopPersistenceAttributeKey.ingredients, toMany: true, rule: .cascadeDeleteRule, to: ingredient, SugarWorkshopPersistenceAttributeKey.recipe, toMany: false, rule: .nullifyDeleteRule)
        link(recipe, SugarWorkshopPersistenceAttributeKey.steps, toMany: true, rule: .cascadeDeleteRule, to: step, SugarWorkshopPersistenceAttributeKey.recipe, toMany: false, rule: .nullifyDeleteRule)
        link(list, SugarWorkshopPersistenceAttributeKey.items, toMany: true, rule: .cascadeDeleteRule, to: item, SugarWorkshopPersistenceAttributeKey.shoppingList, toMany: false, rule: .nullifyDeleteRule)
        let model = NSManagedObjectModel()
        model.entities = [levelProgress, activeMatch, fulfilledOrder, dessertUnlock, achievement, tally, recipe, ingredient, step, pantry, list, item]
        return model
    }

    private static func levelAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.levelIdentifier, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.bestScore, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.bestStars, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.timesCompleted, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.cumulativeMoves, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.updatedAt, .dateAttributeType)
        ]
    }

    private static func recipeAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.name, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.categoryRaw, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.servingCount, .integer32AttributeType, optional: false, defaultValue: 1),
            attribute(SugarWorkshopPersistenceAttributeKey.preparationMinutes, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.cookingMinutes, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.notes, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.isFavorite, .booleanAttributeType, optional: false, defaultValue: false),
            attribute(SugarWorkshopPersistenceAttributeKey.photoFileName, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.updatedAt, .dateAttributeType)
        ]
    }

    private static func ingredientAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.name, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.quantity, .doubleAttributeType, optional: false, defaultValue: 0.0),
            attribute(SugarWorkshopPersistenceAttributeKey.unitRaw, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.sortIndex, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType)
        ]
    }

    private static func stepAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.instructionText, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.sortIndex, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType)
        ]
    }

    private static func pantryAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.name, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.categoryRaw, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.quantity, .doubleAttributeType, optional: false, defaultValue: 0.0),
            attribute(SugarWorkshopPersistenceAttributeKey.unitRaw, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.lowStockThreshold, .doubleAttributeType, optional: false, defaultValue: 0.0),
            attribute(SugarWorkshopPersistenceAttributeKey.purchaseDate, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.expirationDate, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.notes, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.updatedAt, .dateAttributeType)
        ]
    }

    private static func listAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.title, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.isCompleted, .booleanAttributeType, optional: false, defaultValue: false),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.updatedAt, .dateAttributeType)
        ]
    }

    private static func shoppingItemAttributes() -> [NSAttributeDescription] {
        [
            attribute(SugarWorkshopPersistenceAttributeKey.identifier, .UUIDAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.name, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.categoryRaw, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.quantity, .doubleAttributeType, optional: false, defaultValue: 0.0),
            attribute(SugarWorkshopPersistenceAttributeKey.unitRaw, .stringAttributeType),
            attribute(SugarWorkshopPersistenceAttributeKey.isPurchased, .booleanAttributeType, optional: false, defaultValue: false),
            attribute(SugarWorkshopPersistenceAttributeKey.sortIndex, .integer32AttributeType, optional: false, defaultValue: 0),
            attribute(SugarWorkshopPersistenceAttributeKey.createdAt, .dateAttributeType)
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

final class SugarWorkshopOnDevicePersistenceStack {
    let container: NSPersistentContainer

    var viewContext: NSManagedObjectContext { container.viewContext }

    init() throws {
        container = NSPersistentContainer(name: "SugarWorkshop", managedObjectModel: SugarWorkshopOnDeviceSchemaFactory.makeModel())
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
        for name in SugarWorkshopPersistenceCatalogName.all {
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
