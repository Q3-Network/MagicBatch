import CoreData
import Foundation

final class SugarWorkshopRecipeRepository {
    private let gateway: SugarWorkshopManagedPersistenceGateway

    init(gateway: SugarWorkshopManagedPersistenceGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopStoredKitchenRecipeDocument] {
        try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.recipe).compactMap(map).sorted { $0.updatedAt > $1.updatedAt }
    }

    func recipe(id: UUID) throws -> SugarWorkshopStoredKitchenRecipeDocument? {
        guard let object = try gateway.fetchIdentifier(SugarWorkshopPersistenceCatalogName.recipe, id: id) else { return nil }
        return map(object)
    }

    func save(_ recipe: SugarWorkshopStoredKitchenRecipeDocument) throws {
        let object = try gateway.fetchIdentifier(SugarWorkshopPersistenceCatalogName.recipe, id: recipe.id) ?? gateway.make(SugarWorkshopPersistenceCatalogName.recipe)
        object.setValue(recipe.id, forKey: SugarWorkshopPersistenceAttributeKey.identifier)
        object.setValue(recipe.name, forKey: SugarWorkshopPersistenceAttributeKey.name)
        object.setValue(recipe.category.rawValue, forKey: SugarWorkshopPersistenceAttributeKey.categoryRaw)
        object.setValue(Int32(recipe.servingCount), forKey: SugarWorkshopPersistenceAttributeKey.servingCount)
        object.setValue(Int32(recipe.preparationMinutes), forKey: SugarWorkshopPersistenceAttributeKey.preparationMinutes)
        object.setValue(Int32(recipe.cookingMinutes), forKey: SugarWorkshopPersistenceAttributeKey.cookingMinutes)
        object.setValue(recipe.notes, forKey: SugarWorkshopPersistenceAttributeKey.notes)
        object.setValue(recipe.isFavorite, forKey: SugarWorkshopPersistenceAttributeKey.isFavorite)
        object.setValue(recipe.photoFileName, forKey: SugarWorkshopPersistenceAttributeKey.photoFileName)
        object.setValue(recipe.createdAt, forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
        object.setValue(recipe.updatedAt, forKey: SugarWorkshopPersistenceAttributeKey.updatedAt)
        try replaceChildren(of: object, recipe: recipe)
        try gateway.save()
    }

    func delete(id: UUID) throws -> String {
        guard let object = try gateway.fetchIdentifier(SugarWorkshopPersistenceCatalogName.recipe, id: id) else { return "" }
        let photo = SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.photoFileName)
        deleteChildren(of: object)
        gateway.stack.viewContext.delete(object)
        try gateway.save()
        return photo
    }

    private func replaceChildren(of object: NSManagedObject, recipe: SugarWorkshopStoredKitchenRecipeDocument) throws {
        deleteChildren(of: object)
        var ingredientObjects: [NSManagedObject] = []
        for ingredient in recipe.ingredients {
            let child = try gateway.make(SugarWorkshopPersistenceCatalogName.recipeIngredient)
            child.setValue(ingredient.id, forKey: SugarWorkshopPersistenceAttributeKey.identifier)
            child.setValue(ingredient.name, forKey: SugarWorkshopPersistenceAttributeKey.name)
            child.setValue(ingredient.quantity, forKey: SugarWorkshopPersistenceAttributeKey.quantity)
            child.setValue(ingredient.unit.rawValue, forKey: SugarWorkshopPersistenceAttributeKey.unitRaw)
            child.setValue(Int32(ingredient.sortIndex), forKey: SugarWorkshopPersistenceAttributeKey.sortIndex)
            child.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
            child.setValue(object, forKey: SugarWorkshopPersistenceAttributeKey.recipe)
            ingredientObjects.append(child)
        }
        var stepObjects: [NSManagedObject] = []
        for step in recipe.steps {
            let child = try gateway.make(SugarWorkshopPersistenceCatalogName.preparationStep)
            child.setValue(step.id, forKey: SugarWorkshopPersistenceAttributeKey.identifier)
            child.setValue(step.text, forKey: SugarWorkshopPersistenceAttributeKey.instructionText)
            child.setValue(Int32(step.sortIndex), forKey: SugarWorkshopPersistenceAttributeKey.sortIndex)
            child.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
            child.setValue(object, forKey: SugarWorkshopPersistenceAttributeKey.recipe)
            stepObjects.append(child)
        }
        object.setValue(NSSet(array: ingredientObjects), forKey: SugarWorkshopPersistenceAttributeKey.ingredients)
        object.setValue(NSSet(array: stepObjects), forKey: SugarWorkshopPersistenceAttributeKey.steps)
    }

    private func deleteChildren(of object: NSManagedObject) {
        let ingredients = object.value(forKey: SugarWorkshopPersistenceAttributeKey.ingredients) as? Set<NSManagedObject> ?? []
        let steps = object.value(forKey: SugarWorkshopPersistenceAttributeKey.steps) as? Set<NSManagedObject> ?? []
        ingredients.forEach { gateway.stack.viewContext.delete($0) }
        steps.forEach { gateway.stack.viewContext.delete($0) }
    }

    private func map(_ object: NSManagedObject) -> SugarWorkshopStoredKitchenRecipeDocument? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        let category = SugarWorkshopKitchenRecipeCategory(rawValue: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.categoryRaw)) ?? .fruitDesserts
        let ingredientObjects = (object.value(forKey: SugarWorkshopPersistenceAttributeKey.ingredients) as? Set<NSManagedObject> ?? []).compactMap(mapIngredient)
            .sorted { $0.sortIndex < $1.sortIndex }
        let stepObjects = (object.value(forKey: SugarWorkshopPersistenceAttributeKey.steps) as? Set<NSManagedObject> ?? []).compactMap(mapStep)
            .sorted { $0.sortIndex < $1.sortIndex }
        return SugarWorkshopStoredKitchenRecipeDocument(
            id: id,
            name: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.name),
            category: category,
            servingCount: max(1, SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.servingCount)),
            preparationMinutes: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.preparationMinutes),
            cookingMinutes: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.cookingMinutes),
            notes: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.notes),
            isFavorite: SugarWorkshopManagedAttributeReading.bool(object, SugarWorkshopPersistenceAttributeKey.isFavorite),
            photoFileName: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.photoFileName),
            createdAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.updatedAt) ?? Date(),
            ingredients: ingredientObjects,
            steps: stepObjects
        )
    }

    private func mapIngredient(_ object: NSManagedObject) -> SugarWorkshopStoredRecipeIngredientLine? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        let unit = SugarWorkshopMeasurementUnit(rawValue: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.unitRaw)) ?? .grams
        return SugarWorkshopStoredRecipeIngredientLine(
            id: id,
            name: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.name),
            quantity: SugarWorkshopManagedAttributeReading.double(object, SugarWorkshopPersistenceAttributeKey.quantity),
            unit: unit,
            sortIndex: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.sortIndex)
        )
    }

    private func mapStep(_ object: NSManagedObject) -> SugarWorkshopStoredPreparationStepLine? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        return SugarWorkshopStoredPreparationStepLine(
            id: id,
            text: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.instructionText),
            sortIndex: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.sortIndex)
        )
    }
}

final class SugarWorkshopPantryRepository {
    private let gateway: SugarWorkshopManagedPersistenceGateway

    init(gateway: SugarWorkshopManagedPersistenceGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopStoredPantryIngredientEntry] {
        try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.pantryItem).compactMap(map).sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func save(_ item: SugarWorkshopStoredPantryIngredientEntry) throws {
        let object = try gateway.fetchIdentifier(SugarWorkshopPersistenceCatalogName.pantryItem, id: item.id) ?? gateway.make(SugarWorkshopPersistenceCatalogName.pantryItem)
        object.setValue(item.id, forKey: SugarWorkshopPersistenceAttributeKey.identifier)
        object.setValue(item.name, forKey: SugarWorkshopPersistenceAttributeKey.name)
        object.setValue(item.category.rawValue, forKey: SugarWorkshopPersistenceAttributeKey.categoryRaw)
        object.setValue(item.quantity, forKey: SugarWorkshopPersistenceAttributeKey.quantity)
        object.setValue(item.unit.rawValue, forKey: SugarWorkshopPersistenceAttributeKey.unitRaw)
        object.setValue(item.lowStockThreshold, forKey: SugarWorkshopPersistenceAttributeKey.lowStockThreshold)
        object.setValue(item.purchaseDate, forKey: SugarWorkshopPersistenceAttributeKey.purchaseDate)
        object.setValue(item.expirationDate, forKey: SugarWorkshopPersistenceAttributeKey.expirationDate)
        object.setValue(item.notes, forKey: SugarWorkshopPersistenceAttributeKey.notes)
        object.setValue(item.createdAt, forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
        object.setValue(item.updatedAt, forKey: SugarWorkshopPersistenceAttributeKey.updatedAt)
        try gateway.save()
    }

    func delete(id: UUID) throws {
        guard let object = try gateway.fetchIdentifier(SugarWorkshopPersistenceCatalogName.pantryItem, id: id) else { return }
        gateway.stack.viewContext.delete(object)
        try gateway.save()
    }

    private func map(_ object: NSManagedObject) -> SugarWorkshopStoredPantryIngredientEntry? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        let category = SugarWorkshopPantryCategory(rawValue: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.categoryRaw)) ?? .other
        let unit = SugarWorkshopMeasurementUnit(rawValue: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.unitRaw)) ?? .grams
        return SugarWorkshopStoredPantryIngredientEntry(
            id: id,
            name: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.name),
            category: category,
            quantity: SugarWorkshopManagedAttributeReading.double(object, SugarWorkshopPersistenceAttributeKey.quantity),
            unit: unit,
            lowStockThreshold: SugarWorkshopManagedAttributeReading.double(object, SugarWorkshopPersistenceAttributeKey.lowStockThreshold),
            purchaseDate: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.purchaseDate),
            expirationDate: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.expirationDate),
            notes: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.notes),
            createdAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.updatedAt) ?? Date()
        )
    }
}

final class SugarWorkshopShoppingRepository {
    private let gateway: SugarWorkshopManagedPersistenceGateway

    init(gateway: SugarWorkshopManagedPersistenceGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopStoredShoppingListDocument] {
        try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.shoppingList).compactMap(map).sorted { $0.updatedAt > $1.updatedAt }
    }

    func activeList() throws -> SugarWorkshopStoredShoppingListDocument {
        if let existing = try all().first(where: { $0.isCompleted == false }) {
            return existing
        }
        let created = SugarWorkshopStoredShoppingListDocument(
            id: UUID(),
            title: "Market list",
            isCompleted: false,
            createdAt: Date(),
            updatedAt: Date(),
            items: []
        )
        try save(created)
        return created
    }

    func save(_ list: SugarWorkshopStoredShoppingListDocument) throws {
        let object = try gateway.fetchIdentifier(SugarWorkshopPersistenceCatalogName.shoppingList, id: list.id) ?? gateway.make(SugarWorkshopPersistenceCatalogName.shoppingList)
        object.setValue(list.id, forKey: SugarWorkshopPersistenceAttributeKey.identifier)
        object.setValue(list.title, forKey: SugarWorkshopPersistenceAttributeKey.title)
        object.setValue(list.isCompleted, forKey: SugarWorkshopPersistenceAttributeKey.isCompleted)
        object.setValue(list.createdAt, forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
        object.setValue(list.updatedAt, forKey: SugarWorkshopPersistenceAttributeKey.updatedAt)
        let existing = object.value(forKey: SugarWorkshopPersistenceAttributeKey.items) as? Set<NSManagedObject> ?? []
        existing.forEach { gateway.stack.viewContext.delete($0) }
        var children: [NSManagedObject] = []
        for item in list.items {
            let child = try gateway.make(SugarWorkshopPersistenceCatalogName.shoppingItem)
            child.setValue(item.id, forKey: SugarWorkshopPersistenceAttributeKey.identifier)
            child.setValue(item.name, forKey: SugarWorkshopPersistenceAttributeKey.name)
            child.setValue(item.category.rawValue, forKey: SugarWorkshopPersistenceAttributeKey.categoryRaw)
            child.setValue(item.quantity, forKey: SugarWorkshopPersistenceAttributeKey.quantity)
            child.setValue(item.unit.rawValue, forKey: SugarWorkshopPersistenceAttributeKey.unitRaw)
            child.setValue(item.isPurchased, forKey: SugarWorkshopPersistenceAttributeKey.isPurchased)
            child.setValue(Int32(item.sortIndex), forKey: SugarWorkshopPersistenceAttributeKey.sortIndex)
            child.setValue(item.createdAt, forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
            child.setValue(object, forKey: SugarWorkshopPersistenceAttributeKey.shoppingList)
            children.append(child)
        }
        object.setValue(NSSet(array: children), forKey: SugarWorkshopPersistenceAttributeKey.items)
        try gateway.save()
    }

    private func map(_ object: NSManagedObject) -> SugarWorkshopStoredShoppingListDocument? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        let items = (object.value(forKey: SugarWorkshopPersistenceAttributeKey.items) as? Set<NSManagedObject> ?? []).compactMap(mapItem)
            .sorted { $0.sortIndex < $1.sortIndex }
        return SugarWorkshopStoredShoppingListDocument(
            id: id,
            title: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.title),
            isCompleted: SugarWorkshopManagedAttributeReading.bool(object, SugarWorkshopPersistenceAttributeKey.isCompleted),
            createdAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.updatedAt) ?? Date(),
            items: items
        )
    }

    private func mapItem(_ object: NSManagedObject) -> SugarWorkshopStoredShoppingListLine? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        let category = SugarWorkshopPantryCategory(rawValue: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.categoryRaw)) ?? .other
        let unit = SugarWorkshopMeasurementUnit(rawValue: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.unitRaw)) ?? .pieces
        return SugarWorkshopStoredShoppingListLine(
            id: id,
            name: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.name),
            category: category,
            quantity: SugarWorkshopManagedAttributeReading.double(object, SugarWorkshopPersistenceAttributeKey.quantity),
            unit: unit,
            isPurchased: SugarWorkshopManagedAttributeReading.bool(object, SugarWorkshopPersistenceAttributeKey.isPurchased),
            sortIndex: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.sortIndex),
            createdAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.createdAt) ?? Date()
        )
    }
}
