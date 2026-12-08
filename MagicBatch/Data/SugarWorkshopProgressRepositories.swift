import CoreData
import Foundation

final class SugarWorkshopManagedPersistenceGateway {
    let stack: SugarWorkshopOnDevicePersistenceStack

    init(stack: SugarWorkshopOnDevicePersistenceStack) {
        self.stack = stack
    }

    func make(_ name: String) throws -> NSManagedObject {
        guard let description = stack.viewContext.persistentStoreCoordinator?.managedObjectModel.entitiesByName[name] else {
            throw SugarWorkshopPersistenceFailure.missingEntity
        }
        return NSManagedObject(entity: description, insertInto: stack.viewContext)
    }

    func fetchAll(_ name: String) throws -> [NSManagedObject] {
        let request = NSFetchRequest<NSManagedObject>(entityName: name)
        return try stack.viewContext.fetch(request)
    }

    func fetchIdentifier(_ name: String, id: UUID) throws -> NSManagedObject? {
        let request = NSFetchRequest<NSManagedObject>(entityName: name)
        request.predicate = NSPredicate(format: "%K == %@", SugarWorkshopPersistenceAttributeKey.identifier, id as CVarArg)
        request.fetchLimit = 1
        return try stack.viewContext.fetch(request).first
    }

    func fetchInteger(_ name: String, key: String, value: Int) throws -> NSManagedObject? {
        let request = NSFetchRequest<NSManagedObject>(entityName: name)
        request.predicate = NSPredicate(format: "%K == %d", key, value)
        request.fetchLimit = 1
        return try stack.viewContext.fetch(request).first
    }

    func fetchString(_ name: String, key: String, value: String) throws -> NSManagedObject? {
        let request = NSFetchRequest<NSManagedObject>(entityName: name)
        request.predicate = NSPredicate(format: "%K == %@", key, value)
        request.fetchLimit = 1
        return try stack.viewContext.fetch(request).first
    }

    func save() throws {
        try stack.save()
    }
}

enum SugarWorkshopManagedAttributeReading {
    static func text(_ object: NSManagedObject, _ key: String) -> String {
        object.value(forKey: key) as? String ?? ""
    }

    static func uuid(_ object: NSManagedObject, _ key: String) -> UUID? {
        object.value(forKey: key) as? UUID
    }

    static func integer(_ object: NSManagedObject, _ key: String) -> Int {
        (object.value(forKey: key) as? NSNumber)?.intValue ?? 0
    }

    static func double(_ object: NSManagedObject, _ key: String) -> Double {
        (object.value(forKey: key) as? NSNumber)?.doubleValue ?? 0
    }

    static func bool(_ object: NSManagedObject, _ key: String) -> Bool {
        (object.value(forKey: key) as? NSNumber)?.boolValue ?? false
    }

    static func date(_ object: NSManagedObject, _ key: String) -> Date? {
        object.value(forKey: key) as? Date
    }
}

final class SugarWorkshopLevelProgressRepository {
    private let gateway: SugarWorkshopManagedPersistenceGateway

    init(gateway: SugarWorkshopManagedPersistenceGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopStoredLevelProgressEntry] {
        try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.levelProgress).compactMap(map)
    }

    func recordVictory(levelIdentifier: Int, score: Int, stars: Int, movesUsed: Int) throws {
        let now = Date()
        let object = try gateway.fetchInteger(SugarWorkshopPersistenceCatalogName.levelProgress, key: SugarWorkshopPersistenceAttributeKey.levelIdentifier, value: levelIdentifier)
            ?? gateway.make(SugarWorkshopPersistenceCatalogName.levelProgress)
        if SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) == nil {
            object.setValue(UUID(), forKey: SugarWorkshopPersistenceAttributeKey.identifier)
            object.setValue(now, forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
        }
        object.setValue(Int32(levelIdentifier), forKey: SugarWorkshopPersistenceAttributeKey.levelIdentifier)
        let previousBest = SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.bestScore)
        let previousStars = SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.bestStars)
        let times = SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.timesCompleted)
        let moves = SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.cumulativeMoves)
        object.setValue(Int32(max(previousBest, score)), forKey: SugarWorkshopPersistenceAttributeKey.bestScore)
        object.setValue(Int32(max(previousStars, stars)), forKey: SugarWorkshopPersistenceAttributeKey.bestStars)
        object.setValue(Int32(times + 1), forKey: SugarWorkshopPersistenceAttributeKey.timesCompleted)
        object.setValue(Int32(moves + movesUsed), forKey: SugarWorkshopPersistenceAttributeKey.cumulativeMoves)
        object.setValue(now, forKey: SugarWorkshopPersistenceAttributeKey.updatedAt)
        try gateway.save()
    }

    private func map(_ object: NSManagedObject) -> SugarWorkshopStoredLevelProgressEntry? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        return SugarWorkshopStoredLevelProgressEntry(
            id: id,
            levelIdentifier: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.levelIdentifier),
            bestScore: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.bestScore),
            bestStars: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.bestStars),
            timesCompleted: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.timesCompleted),
            cumulativeMoves: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.cumulativeMoves),
            createdAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.updatedAt) ?? Date()
        )
    }
}

final class SugarWorkshopActiveMatchRepository {
    private let gateway: SugarWorkshopManagedPersistenceGateway

    init(gateway: SugarWorkshopManagedPersistenceGateway) { self.gateway = gateway }

    func load() throws -> SugarWorkshopGameSnapshot? {
        let rows = try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.activeMatch)
        guard let text = rows.first.map({ SugarWorkshopManagedAttributeReading.text($0, SugarWorkshopPersistenceAttributeKey.snapshotJSON) }), text.isEmpty == false else {
            return nil
        }
        return try? SugarWorkshopSnapshotCoder.decode(text)
    }

    func save(_ snapshot: SugarWorkshopGameSnapshot) throws {
        let rows = try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.activeMatch)
        let object: NSManagedObject
        if let existing = rows.first {
            object = existing
        } else {
            object = try gateway.make(SugarWorkshopPersistenceCatalogName.activeMatch)
        }
        if SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) == nil {
            object.setValue(UUID(), forKey: SugarWorkshopPersistenceAttributeKey.identifier)
            object.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
        }
        object.setValue(try SugarWorkshopSnapshotCoder.encode(snapshot), forKey: SugarWorkshopPersistenceAttributeKey.snapshotJSON)
        object.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.updatedAt)
        for extra in rows.dropFirst() {
            gateway.stack.viewContext.delete(extra)
        }
        try gateway.save()
    }

    func clear() throws {
        let rows = try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.activeMatch)
        rows.forEach { gateway.stack.viewContext.delete($0) }
        try gateway.save()
    }
}

final class SugarWorkshopOrderHistoryRepository {
    private let gateway: SugarWorkshopManagedPersistenceGateway

    init(gateway: SugarWorkshopManagedPersistenceGateway) { self.gateway = gateway }

    func allOrders() throws -> [SugarWorkshopStoredFulfilledOrderEntry] {
        try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.fulfilledOrder).compactMap(mapOrder)
    }

    func allDesserts() throws -> [SugarWorkshopStoredDessertUnlockEntry] {
        try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.dessertUnlock).compactMap(mapDessert)
    }

    func record(orderIdentifier: String, levelIdentifier: Int, dessertIdentifier: String) throws {
        let order = try gateway.make(SugarWorkshopPersistenceCatalogName.fulfilledOrder)
        order.setValue(UUID(), forKey: SugarWorkshopPersistenceAttributeKey.identifier)
        order.setValue(orderIdentifier, forKey: SugarWorkshopPersistenceAttributeKey.orderIdentifier)
        order.setValue(Int32(levelIdentifier), forKey: SugarWorkshopPersistenceAttributeKey.levelIdentifier)
        order.setValue(dessertIdentifier, forKey: SugarWorkshopPersistenceAttributeKey.dessertIdentifier)
        order.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
        let existing = try gateway.fetchString(SugarWorkshopPersistenceCatalogName.dessertUnlock, key: SugarWorkshopPersistenceAttributeKey.dessertIdentifier, value: dessertIdentifier)
        let unlock: NSManagedObject
        if let existing {
            unlock = existing
        } else {
            unlock = try gateway.make(SugarWorkshopPersistenceCatalogName.dessertUnlock)
        }
        if SugarWorkshopManagedAttributeReading.uuid(unlock, SugarWorkshopPersistenceAttributeKey.identifier) == nil {
            unlock.setValue(UUID(), forKey: SugarWorkshopPersistenceAttributeKey.identifier)
            unlock.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
        }
        unlock.setValue(dessertIdentifier, forKey: SugarWorkshopPersistenceAttributeKey.dessertIdentifier)
        let count = SugarWorkshopManagedAttributeReading.integer(unlock, SugarWorkshopPersistenceAttributeKey.completionCount)
        unlock.setValue(Int32(count + 1), forKey: SugarWorkshopPersistenceAttributeKey.completionCount)
        unlock.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.updatedAt)
        try gateway.save()
    }

    private func mapOrder(_ object: NSManagedObject) -> SugarWorkshopStoredFulfilledOrderEntry? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        return SugarWorkshopStoredFulfilledOrderEntry(
            id: id,
            orderIdentifier: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.orderIdentifier),
            levelIdentifier: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.levelIdentifier),
            dessertIdentifier: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.dessertIdentifier),
            createdAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.createdAt) ?? Date()
        )
    }

    private func mapDessert(_ object: NSManagedObject) -> SugarWorkshopStoredDessertUnlockEntry? {
        guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
        return SugarWorkshopStoredDessertUnlockEntry(
            id: id,
            dessertIdentifier: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.dessertIdentifier),
            completionCount: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.completionCount),
            createdAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.updatedAt) ?? Date()
        )
    }
}

final class SugarWorkshopAchievementRepository {
    private let gateway: SugarWorkshopManagedPersistenceGateway

    init(gateway: SugarWorkshopManagedPersistenceGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopStoredAchievementUnlockEntry] {
        try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.achievementUnlock).compactMap { object in
            guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
            return SugarWorkshopStoredAchievementUnlockEntry(
                id: id,
                achievementIdentifier: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.achievementIdentifier),
                createdAt: SugarWorkshopManagedAttributeReading.date(object, SugarWorkshopPersistenceAttributeKey.createdAt) ?? Date()
            )
        }
    }

    func unlock(identifiers: [String]) throws {
        let existing = try all().map(\.achievementIdentifier)
        var changed = false
        for identifier in identifiers where existing.contains(identifier) == false {
            let object = try gateway.make(SugarWorkshopPersistenceCatalogName.achievementUnlock)
            object.setValue(UUID(), forKey: SugarWorkshopPersistenceAttributeKey.identifier)
            object.setValue(identifier, forKey: SugarWorkshopPersistenceAttributeKey.achievementIdentifier)
            object.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
            changed = true
        }
        if changed { try gateway.save() }
    }
}

final class SugarWorkshopIngredientTallyRepository {
    private let gateway: SugarWorkshopManagedPersistenceGateway

    init(gateway: SugarWorkshopManagedPersistenceGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopStoredIngredientCollectionTally] {
        try gateway.fetchAll(SugarWorkshopPersistenceCatalogName.ingredientTally).compactMap { object in
            guard let id = SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) else { return nil }
            return SugarWorkshopStoredIngredientCollectionTally(
                id: id,
                ingredientRaw: SugarWorkshopManagedAttributeReading.text(object, SugarWorkshopPersistenceAttributeKey.ingredientRaw),
                collectedCount: SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.collectedCount)
            )
        }
    }

    func add(counts: [String: Int]) throws {
        guard counts.isEmpty == false else { return }
        for (raw, amount) in counts where amount > 0 {
            let object = try gateway.fetchString(SugarWorkshopPersistenceCatalogName.ingredientTally, key: SugarWorkshopPersistenceAttributeKey.ingredientRaw, value: raw)
                ?? gateway.make(SugarWorkshopPersistenceCatalogName.ingredientTally)
            if SugarWorkshopManagedAttributeReading.uuid(object, SugarWorkshopPersistenceAttributeKey.identifier) == nil {
                object.setValue(UUID(), forKey: SugarWorkshopPersistenceAttributeKey.identifier)
                object.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.createdAt)
            }
            object.setValue(raw, forKey: SugarWorkshopPersistenceAttributeKey.ingredientRaw)
            let current = SugarWorkshopManagedAttributeReading.integer(object, SugarWorkshopPersistenceAttributeKey.collectedCount)
            object.setValue(Int32(current + amount), forKey: SugarWorkshopPersistenceAttributeKey.collectedCount)
            object.setValue(Date(), forKey: SugarWorkshopPersistenceAttributeKey.updatedAt)
        }
        try gateway.save()
    }
}
