import CoreData
import Foundation

final class SugarWorkshopManagedRecordGateway {
    let stack: SugarWorkshopCoreDataStack

    init(stack: SugarWorkshopCoreDataStack) {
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
        request.predicate = NSPredicate(format: "%K == %@", SugarWorkshopRecordKey.identifier, id as CVarArg)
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

enum SugarWorkshopRecordReading {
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
    private let gateway: SugarWorkshopManagedRecordGateway

    init(gateway: SugarWorkshopManagedRecordGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopLevelProgressRecord] {
        try gateway.fetchAll(SugarWorkshopEntityName.levelProgress).compactMap(map)
    }

    func recordVictory(levelIdentifier: Int, score: Int, stars: Int, movesUsed: Int) throws {
        let now = Date()
        let object = try gateway.fetchInteger(SugarWorkshopEntityName.levelProgress, key: SugarWorkshopRecordKey.levelIdentifier, value: levelIdentifier)
            ?? gateway.make(SugarWorkshopEntityName.levelProgress)
        if SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) == nil {
            object.setValue(UUID(), forKey: SugarWorkshopRecordKey.identifier)
            object.setValue(now, forKey: SugarWorkshopRecordKey.createdAt)
        }
        object.setValue(Int32(levelIdentifier), forKey: SugarWorkshopRecordKey.levelIdentifier)
        let previousBest = SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.bestScore)
        let previousStars = SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.bestStars)
        let times = SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.timesCompleted)
        let moves = SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.cumulativeMoves)
        object.setValue(Int32(max(previousBest, score)), forKey: SugarWorkshopRecordKey.bestScore)
        object.setValue(Int32(max(previousStars, stars)), forKey: SugarWorkshopRecordKey.bestStars)
        object.setValue(Int32(times + 1), forKey: SugarWorkshopRecordKey.timesCompleted)
        object.setValue(Int32(moves + movesUsed), forKey: SugarWorkshopRecordKey.cumulativeMoves)
        object.setValue(now, forKey: SugarWorkshopRecordKey.updatedAt)
        try gateway.save()
    }

    private func map(_ object: NSManagedObject) -> SugarWorkshopLevelProgressRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        return SugarWorkshopLevelProgressRecord(
            id: id,
            levelIdentifier: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.levelIdentifier),
            bestScore: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.bestScore),
            bestStars: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.bestStars),
            timesCompleted: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.timesCompleted),
            cumulativeMoves: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.cumulativeMoves),
            createdAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.updatedAt) ?? Date()
        )
    }
}

final class SugarWorkshopActiveMatchRepository {
    private let gateway: SugarWorkshopManagedRecordGateway

    init(gateway: SugarWorkshopManagedRecordGateway) { self.gateway = gateway }

    func load() throws -> SugarWorkshopGameSnapshot? {
        let rows = try gateway.fetchAll(SugarWorkshopEntityName.activeMatch)
        guard let text = rows.first.map({ SugarWorkshopRecordReading.text($0, SugarWorkshopRecordKey.snapshotJSON) }), text.isEmpty == false else {
            return nil
        }
        return try? SugarWorkshopSnapshotCoder.decode(text)
    }

    func save(_ snapshot: SugarWorkshopGameSnapshot) throws {
        let rows = try gateway.fetchAll(SugarWorkshopEntityName.activeMatch)
        let object: NSManagedObject
        if let existing = rows.first {
            object = existing
        } else {
            object = try gateway.make(SugarWorkshopEntityName.activeMatch)
        }
        if SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) == nil {
            object.setValue(UUID(), forKey: SugarWorkshopRecordKey.identifier)
            object.setValue(Date(), forKey: SugarWorkshopRecordKey.createdAt)
        }
        object.setValue(try SugarWorkshopSnapshotCoder.encode(snapshot), forKey: SugarWorkshopRecordKey.snapshotJSON)
        object.setValue(Date(), forKey: SugarWorkshopRecordKey.updatedAt)
        for extra in rows.dropFirst() {
            gateway.stack.viewContext.delete(extra)
        }
        try gateway.save()
    }

    func clear() throws {
        let rows = try gateway.fetchAll(SugarWorkshopEntityName.activeMatch)
        rows.forEach { gateway.stack.viewContext.delete($0) }
        try gateway.save()
    }
}

final class SugarWorkshopOrderHistoryRepository {
    private let gateway: SugarWorkshopManagedRecordGateway

    init(gateway: SugarWorkshopManagedRecordGateway) { self.gateway = gateway }

    func allOrders() throws -> [SugarWorkshopFulfilledOrderRecord] {
        try gateway.fetchAll(SugarWorkshopEntityName.fulfilledOrder).compactMap(mapOrder)
    }

    func allDesserts() throws -> [SugarWorkshopDessertUnlockRecord] {
        try gateway.fetchAll(SugarWorkshopEntityName.dessertUnlock).compactMap(mapDessert)
    }

    func record(orderIdentifier: String, levelIdentifier: Int, dessertIdentifier: String) throws {
        let order = try gateway.make(SugarWorkshopEntityName.fulfilledOrder)
        order.setValue(UUID(), forKey: SugarWorkshopRecordKey.identifier)
        order.setValue(orderIdentifier, forKey: SugarWorkshopRecordKey.orderIdentifier)
        order.setValue(Int32(levelIdentifier), forKey: SugarWorkshopRecordKey.levelIdentifier)
        order.setValue(dessertIdentifier, forKey: SugarWorkshopRecordKey.dessertIdentifier)
        order.setValue(Date(), forKey: SugarWorkshopRecordKey.createdAt)
        let existing = try gateway.fetchString(SugarWorkshopEntityName.dessertUnlock, key: SugarWorkshopRecordKey.dessertIdentifier, value: dessertIdentifier)
        let unlock: NSManagedObject
        if let existing {
            unlock = existing
        } else {
            unlock = try gateway.make(SugarWorkshopEntityName.dessertUnlock)
        }
        if SugarWorkshopRecordReading.uuid(unlock, SugarWorkshopRecordKey.identifier) == nil {
            unlock.setValue(UUID(), forKey: SugarWorkshopRecordKey.identifier)
            unlock.setValue(Date(), forKey: SugarWorkshopRecordKey.createdAt)
        }
        unlock.setValue(dessertIdentifier, forKey: SugarWorkshopRecordKey.dessertIdentifier)
        let count = SugarWorkshopRecordReading.integer(unlock, SugarWorkshopRecordKey.completionCount)
        unlock.setValue(Int32(count + 1), forKey: SugarWorkshopRecordKey.completionCount)
        unlock.setValue(Date(), forKey: SugarWorkshopRecordKey.updatedAt)
        try gateway.save()
    }

    private func mapOrder(_ object: NSManagedObject) -> SugarWorkshopFulfilledOrderRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        return SugarWorkshopFulfilledOrderRecord(
            id: id,
            orderIdentifier: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.orderIdentifier),
            levelIdentifier: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.levelIdentifier),
            dessertIdentifier: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.dessertIdentifier),
            createdAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.createdAt) ?? Date()
        )
    }

    private func mapDessert(_ object: NSManagedObject) -> SugarWorkshopDessertUnlockRecord? {
        guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
        return SugarWorkshopDessertUnlockRecord(
            id: id,
            dessertIdentifier: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.dessertIdentifier),
            completionCount: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.completionCount),
            createdAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.createdAt) ?? Date(),
            updatedAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.updatedAt) ?? Date()
        )
    }
}

final class SugarWorkshopAchievementRepository {
    private let gateway: SugarWorkshopManagedRecordGateway

    init(gateway: SugarWorkshopManagedRecordGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopAchievementUnlockRecord] {
        try gateway.fetchAll(SugarWorkshopEntityName.achievementUnlock).compactMap { object in
            guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
            return SugarWorkshopAchievementUnlockRecord(
                id: id,
                achievementIdentifier: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.achievementIdentifier),
                createdAt: SugarWorkshopRecordReading.date(object, SugarWorkshopRecordKey.createdAt) ?? Date()
            )
        }
    }

    func unlock(identifiers: [String]) throws {
        let existing = try all().map(\.achievementIdentifier)
        var changed = false
        for identifier in identifiers where existing.contains(identifier) == false {
            let object = try gateway.make(SugarWorkshopEntityName.achievementUnlock)
            object.setValue(UUID(), forKey: SugarWorkshopRecordKey.identifier)
            object.setValue(identifier, forKey: SugarWorkshopRecordKey.achievementIdentifier)
            object.setValue(Date(), forKey: SugarWorkshopRecordKey.createdAt)
            changed = true
        }
        if changed { try gateway.save() }
    }
}

final class SugarWorkshopIngredientTallyRepository {
    private let gateway: SugarWorkshopManagedRecordGateway

    init(gateway: SugarWorkshopManagedRecordGateway) { self.gateway = gateway }

    func all() throws -> [SugarWorkshopIngredientTallyRecord] {
        try gateway.fetchAll(SugarWorkshopEntityName.ingredientTally).compactMap { object in
            guard let id = SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) else { return nil }
            return SugarWorkshopIngredientTallyRecord(
                id: id,
                ingredientRaw: SugarWorkshopRecordReading.text(object, SugarWorkshopRecordKey.ingredientRaw),
                collectedCount: SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.collectedCount)
            )
        }
    }

    func add(counts: [String: Int]) throws {
        guard counts.isEmpty == false else { return }
        for (raw, amount) in counts where amount > 0 {
            let object = try gateway.fetchString(SugarWorkshopEntityName.ingredientTally, key: SugarWorkshopRecordKey.ingredientRaw, value: raw)
                ?? gateway.make(SugarWorkshopEntityName.ingredientTally)
            if SugarWorkshopRecordReading.uuid(object, SugarWorkshopRecordKey.identifier) == nil {
                object.setValue(UUID(), forKey: SugarWorkshopRecordKey.identifier)
                object.setValue(Date(), forKey: SugarWorkshopRecordKey.createdAt)
            }
            object.setValue(raw, forKey: SugarWorkshopRecordKey.ingredientRaw)
            let current = SugarWorkshopRecordReading.integer(object, SugarWorkshopRecordKey.collectedCount)
            object.setValue(Int32(current + amount), forKey: SugarWorkshopRecordKey.collectedCount)
            object.setValue(Date(), forKey: SugarWorkshopRecordKey.updatedAt)
        }
        try gateway.save()
    }
}
