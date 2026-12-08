import CoreData
import Foundation

final class SugarWorkshopRecipeRepository {
    private let gateway: SugarWorkshopManagedRecordGateway

    init(gateway: SugarWorkshopManagedRecordGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopRecipeRecord] {
        try gateway.fetchAll(SugarWorkshopEntityName.recipe).compactMap(map).sorted { $0.updatedAt > $1.updatedAt }
    }

    func recipe(id: UUID) throws -> SugarWorkshopRecipeRecord? {
        guard let object = try gateway.fetchIdentifier(SugarWorkshopEntityName.recipe, id: id) else { return nil }
        return map(object)
    }

    func save(_ recipe: SugarWorkshopRecipeRecord) throws {
        let object = try gateway.fetchIdentifier(SugarWorkshopEntityName.recipe, id: recipe.id) ?? gateway.make(SugarWorkshopEntityName.recipe)
        object.setValue(recipe.id, forKey: SugarWorkshopRecordKey.identifier)
        object.setValue(recipe.name, forKey: SugarWorkshopRecordKey.name)
        object.setValue(recipe.category.rawValue, forKey: SugarWorkshopRecordKey.categoryRaw)
        object.setValue(Int32(recipe.servingCount), forKey: SugarWorkshopRecordKey.servingCount)
        object.setValue(Int32(recipe.preparationMinutes), forKey: SugarWorkshopRecordKey.preparationMinutes)
        object.setValue(Int32(recipe.cookingMinutes), forKey: SugarWorkshopRecordKey.cookingMinutes)
        object.setValue(recipe.notes, forKey: SugarWorkshopRecordKey.notes)
        object.setValue(recipe.isFavorite, forKey: SugarWorkshopRecordKey.isFavorite)
        object.setValue(recipe.photoFileName, forKey: SugarWorkshopRecordKey.photoFileName)
        object.setValue(recipe.createdAt, forKey: SugarWorkshopRecordKey.createdAt)
        object.setValue(recipe.updatedAt, forKey: SugarWorkshopRecordKey.updatedAt)
        try replaceChildren(of: object, recipe: recipe)
        try gateway.save()
    }

    func delete(id: UUID) throws -> String {
        guard let object = try gateway.fetchIdentifier(SugarWorkshopEntityName.recipe, id: id) else { return "" }
        let photo = SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.photoFileName)
        deleteChildren(of: object)
        gateway.stack.viewContext.delete(object)
        try gateway.save()
        return photo
    }

    private func replaceChildren(of object: NSManagedObject, recipe: SugarWorkshopRecipeRecord) throws {
        deleteChildren(of: object)
        var ingredientObjects: [NSManagedObject] = []
        for ingredient in recipe.ingredients {
            let child = try gateway.make(SugarWorkshopEntityName.recipeIngredient)
            child.setValue(ingredient.id, forKey: SugarWorkshopRecordKey.identifier)
            child.setValue(ingredient.name, forKey: SugarWorkshopRecordKey.name)
            child.setValue(ingredient.quantity, forKey: SugarWorkshopRecordKey.quantity)
            child.setValue(ingredient.unit.rawValue, forKey: SugarWorkshopRecordKey.unitRaw)
            child.setValue(Int32(ingredient.sortIndex), forKey: SugarWorkshopRecordKey.sortIndex)
            child.setValue(Date(), forKey: SugarWorkshopRecordKey.createdAt)
            child.setValue(object, forKey: SugarWorkshopRecordKey.recipe)
            ingredientObjects.append(child)
        }
        var stepObjects: [NSManagedObject] = []
        for step in recipe.steps {
            let child = try gateway.make(SugarWorkshopEntityName.preparationStep)
            child.setValue(step.id, forKey: SugarWorkshopRecordKey.identifier)
            child.setValue(step.text, forKey: SugarWorkshopRecordKey.instructionText)
            child.setValue(Int32(step.sortIndex), forKey: SugarWorkshopRecordKey.sortIndex)
            child.setValue(Date(), forKey: SugarWorkshopRecordKey.createdAt)
            child.setValue(object, forKey: SugarWorkshopRecordKey.recipe)
            stepObjects.append(child)
        }
        object.setValue(NSSet(array: ingredientObjects), forKey: SugarWorkshopRecordKey.ingredients)
        object.setValue(NSSet(array: stepObjects), forKey: SugarWorkshopRecordKey.steps)
    }

    private func deleteChildren(of object: NSManagedObject) {
        let ingredients = object.value(forKey: SugarWorkshopRecordKey.ingredients) as? Set<NSManagedObject> ?? []
        let steps = object.value(forKey: SugarWorkshopRecordKey.steps) as? Set<NSManagedObject> ?? []
        ingredients.forEach { gateway.stack.viewContext.delete($0) }
        steps.forEach { gateway.stack.viewContext.delete($0) }
    }

    private func map(_ object: NSManagedObject) -> SugarWorkshopRecipeRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        let category = SugarWorkshopKitchenRecipeCategory(rawValue: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.categoryRaw)) ?? .fruitDesserts
        let ingredientObjects = (object.value(forKey: SugarWorkshopRecordKey.ingredients) as? Set<NSManagedObject> ?? []).compactMap(mapIngredient)
            .sorted { $0.sortIndex < $1.sortIndex }
        let stepObjects = (object.value(forKey: SugarWorkshopRecordKey.steps) as? Set<NSManagedObject> ?? []).compactMap(mapStep)
            .sorted { $0.sortIndex < $1.sortIndex }
        return SugarWorkshopRecipeRecord(
            id: id,
            name: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.name),
            category: category,
            servingCount: max(1, SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.servingCount)),
            preparationMinutes: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.preparationMinutes),
            cookingMinutes: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.cookingMinutes),
            notes: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.notes),
            isFavorite: SugarWorkshopRecordReading.bool(object, SugarWorkshopRecordKey.isFavorite),
            photoFileName: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.photoFileName),
            createdAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.updatedAt) ?? Date(),
            ingredients: ingredientObjects,
            steps: stepObjects
        )
    }

    private func mapIngredient(_ object: NSManagedObject) -> SugarWorkshopRecipeIngredientRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        let unit = SugarWorkshopMeasurementUnit(rawValue: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.unitRaw)) ?? .grams
        return SugarWorkshopRecipeIngredientRecord(
            id: id,
            name: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.name),
            quantity: SugarWorkshopRecordReading.double(object, SugarWorkshopRecordKey.quantity),
            unit: unit,
            sortIndex: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.sortIndex)
        )
    }

    private func mapStep(_ object: NSManagedObject) -> SugarWorkshopPreparationStepRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        return SugarWorkshopPreparationStepRecord(
            id: id,
            text: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.instructionText),
            sortIndex: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.sortIndex)
        )
    }
}

final class SugarWorkshopPantryRepository {
    private let gateway: SugarWorkshopManagedRecordGateway

    init(gateway: SugarWorkshopManagedRecordGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopPantryItemRecord] {
        try gateway.fetchAll(SugarWorkshopEntityName.pantryItem).compactMap(map).sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func save(_ item: SugarWorkshopPantryItemRecord) throws {
        let object = try gateway.fetchIdentifier(SugarWorkshopEntityName.pantryItem, id: item.id) ?? gateway.make(SugarWorkshopEntityName.pantryItem)
        object.setValue(item.id, forKey: SugarWorkshopRecordKey.identifier)
        object.setValue(item.name, forKey: SugarWorkshopRecordKey.name)
        object.setValue(item.category.rawValue, forKey: SugarWorkshopRecordKey.categoryRaw)
        object.setValue(item.quantity, forKey: SugarWorkshopRecordKey.quantity)
        object.setValue(item.unit.rawValue, forKey: SugarWorkshopRecordKey.unitRaw)
        object.setValue(item.lowStockThreshold, forKey: SugarWorkshopRecordKey.lowStockThreshold)
        object.setValue(item.purchaseDate, forKey: SugarWorkshopRecordKey.purchaseDate)
        object.setValue(item.expirationDate, forKey: SugarWorkshopRecordKey.expirationDate)
        object.setValue(item.notes, forKey: SugarWorkshopRecordKey.notes)
        object.setValue(item.createdAt, forKey: SugarWorkshopRecordKey.createdAt)
        object.setValue(item.updatedAt, forKey: SugarWorkshopRecordKey.updatedAt)
        try gateway.save()
    }

    func delete(id: UUID) throws {
        guard let object = try gateway.fetchIdentifier(SugarWorkshopEntityName.pantryItem, id: id) else { return }
        gateway.stack.viewContext.delete(object)
        try gateway.save()
    }

    private func map(_ object: NSManagedObject) -> SugarWorkshopPantryItemRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        let category = SugarWorkshopPantryCategory(rawValue: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.categoryRaw)) ?? .other
        let unit = SugarWorkshopMeasurementUnit(rawValue: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.unitRaw)) ?? .grams
        return SugarWorkshopPantryItemRecord(
            id: id,
            name: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.name),
            category: category,
            quantity: SugarWorkshopRecordReading.double(object, SugarWorkshopRecordKey.quantity),
            unit: unit,
            lowStockThreshold: SugarWorkshopRecordReading.double(object, SugarWorkshopRecordKey.lowStockThreshold),
            purchaseDate: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.purchaseDate),
            expirationDate: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.expirationDate),
            notes: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.notes),
            createdAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.updatedAt) ?? Date()
        )
    }
}

final class SugarWorkshopShoppingRepository {
    private let gateway: SugarWorkshopManagedRecordGateway

    init(gateway: SugarWorkshopManagedRecordGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopShoppingListRecord] {
        try gateway.fetchAll(SugarWorkshopEntityName.shoppingList).compactMap(map).sorted { $0.updatedAt > $1.updatedAt }
    }

    func activeList() throws -> SugarWorkshopShoppingListRecord {
        if let existing = try all().first(where: { $0.isCompleted == false }) {
            return existing
        }
        let created = SugarWorkshopShoppingListRecord(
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

    func save(_ list: SugarWorkshopShoppingListRecord) throws {
        let object = try gateway.fetchIdentifier(SugarWorkshopEntityName.shoppingList, id: list.id) ?? gateway.make(SugarWorkshopEntityName.shoppingList)
        object.setValue(list.id, forKey: SugarWorkshopRecordKey.identifier)
        object.setValue(list.title, forKey: SugarWorkshopRecordKey.title)
        object.setValue(list.isCompleted, forKey: SugarWorkshopRecordKey.isCompleted)
        object.setValue(list.createdAt, forKey: SugarWorkshopRecordKey.createdAt)
        object.setValue(list.updatedAt, forKey: SugarWorkshopRecordKey.updatedAt)
        let existing = object.value(forKey: SugarWorkshopRecordKey.items) as? Set<NSManagedObject> ?? []
        existing.forEach { gateway.stack.viewContext.delete($0) }
        var children: [NSManagedObject] = []
        for item in list.items {
            let child = try gateway.make(SugarWorkshopEntityName.shoppingItem)
            child.setValue(item.id, forKey: SugarWorkshopRecordKey.identifier)
            child.setValue(item.name, forKey: SugarWorkshopRecordKey.name)
            child.setValue(item.category.rawValue, forKey: SugarWorkshopRecordKey.categoryRaw)
            child.setValue(item.quantity, forKey: SugarWorkshopRecordKey.quantity)
            child.setValue(item.unit.rawValue, forKey: SugarWorkshopRecordKey.unitRaw)
            child.setValue(item.isPurchased, forKey: SugarWorkshopRecordKey.isPurchased)
            child.setValue(Int32(item.sortIndex), forKey: SugarWorkshopRecordKey.sortIndex)
            child.setValue(item.createdAt, forKey: SugarWorkshopRecordKey.createdAt)
            child.setValue(object, forKey: SugarWorkshopRecordKey.shoppingList)
            children.append(child)
        }
        object.setValue(NSSet(array: children), forKey: SugarWorkshopRecordKey.items)
        try gateway.save()
    }

    private func map(_ object: NSManagedObject) -> SugarWorkshopShoppingListRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        let items = (object.value(forKey: SugarWorkshopRecordKey.items) as? Set<NSManagedObject> ?? []).compactMap(mapItem)
            .sorted { $0.sortIndex < $1.sortIndex }
        return SugarWorkshopShoppingListRecord(
            id: id,
            title: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.title),
            isCompleted: SugarWorkshopRecordReading.bool(object, SugarWorkshopRecordKey.isCompleted),
            createdAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.updatedAt) ?? Date(),
            items: items
        )
    }

    private func mapItem(_ object: NSManagedObject) -> SugarWorkshopShoppingItemRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        let category = SugarWorkshopPantryCategory(rawValue: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.categoryRaw)) ?? .other
        let unit = SugarWorkshopMeasurementUnit(rawValue: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.unitRaw)) ?? .pieces
        return SugarWorkshopShoppingItemRecord(
            id: id,
            name: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.name),
            category: category,
            quantity: SugarWorkshopRecordReading.double(object, SugarWorkshopRecordKey.quantity),
            unit: unit,
            isPurchased: SugarWorkshopRecordReading.bool(object, SugarWorkshopRecordKey.isPurchased),
            sortIndex: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.sortIndex),
            createdAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.createdAt) ?? Date()
        )
    }
}
