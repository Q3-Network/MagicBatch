import Foundation

struct SugarWorkshopSeededCursor {
    var state: UInt64

    mutating func nextInt(_ upper: Int) -> Int {
        guard upper > 0 else { return 0 }
        state = state &* 6364136223846793005 &+ 1442695040888963407
        if state == 0 { state = 0xA5A5A5A5 }
        return Int(state % UInt64(upper))
    }
}

struct SugarWorkshopGameEngine {
    func openingSnapshot(for configuration: SugarWorkshopLevelConfiguration) -> SugarWorkshopGameSnapshot {
        var snapshot = SugarWorkshopGameSnapshot(
            schemaVersion: 1,
            levelIdentifier: configuration.identifier,
            width: configuration.width,
            height: configuration.height,
            cells: Array(repeating: SugarWorkshopMatchBoardCellCondition.open(), count: configuration.width * configuration.height),
            orders: configuration.orders.map {
                SugarWorkshopActiveDessertOrderProgress(
                    identifier: $0.identifier,
                    title: $0.title,
                    sequence: $0.sequence,
                    dessertIdentifier: $0.dessertIdentifier,
                    progressIndex: 0,
                    isFulfilled: false
                )
            },
            movesRemaining: configuration.moveLimit,
            moveLimit: configuration.moveLimit,
            score: 0,
            allowsDiagonal: configuration.allowsDiagonal,
            ingredientPool: configuration.ingredientPool.isEmpty ? [.strawberry, .cream, .chocolate] : configuration.ingredientPool,
            status: .playing,
            collectedKindCounts: [:],
            randomState: configuration.seed == 0 ? 1 : configuration.seed,
            resolutionSerial: 0,
            threeStarMaxMoves: configuration.threeStarMaxMoves,
            twoStarMaxMoves: configuration.twoStarMaxMoves
        )
        var reserved: [Int] = []
        var kept: [SugarWorkshopActiveDessertOrderProgress] = []
        for order in snapshot.orders {
            if let path = findPath(length: order.sequence.count, snapshot: snapshot, blocked: Set(reserved)) {
                for (step, index) in path.enumerated() where step < order.sequence.count {
                    snapshot.cells[index].payload = SugarWorkshopIngredientPayload(
                        token: UUID(),
                        kind: order.sequence[step],
                        iceLayers: 0,
                        wrapLayers: 0,
                        isWildcard: false
                    )
                }
                reserved.append(contentsOf: path)
                kept.append(order)
            }
        }
        if kept.isEmpty == false {
            snapshot.orders = kept
        }
        placeChocolate(count: configuration.chocolateCount, durability: configuration.chocolateDurability, reserved: Set(reserved), snapshot: &snapshot)
        fillEmpty(&snapshot)
        placeLocks(frozen: configuration.frozenCount, wrapped: configuration.wrappedCount, reserved: reserved, snapshot: &snapshot)
        placeExtras(configuration: configuration, reserved: Set(reserved), snapshot: &snapshot)
        if hasAnyCommit(snapshot) == false {
            _ = forceStamp(&snapshot)
        }
        return snapshot
    }

    func prepareSavedGame(_ saved: SugarWorkshopGameSnapshot) -> SugarWorkshopGameSnapshot {
        guard saved.status == .playing else { return saved }
        var snapshot = saved
        if ensurePlayable(&snapshot) { snapshot.resolutionSerial += 1 }
        return snapshot
    }

    func interpretTouch(index: Int?, chain: [Int], snapshot: SugarWorkshopGameSnapshot) -> SugarWorkshopTouchEffect {
        guard snapshot.status == .playing, let index, snapshot.cells.indices.contains(index) else { return .unchanged }
        if let position = chain.firstIndex(of: index) {
            return .updated(Array(chain.prefix(position + 1)))
        }
        var proposal = chain
        if let last = proposal.last {
            guard neighborIndices(of: last, snapshot: snapshot).contains(index) else { return .rejected }
        }
        proposal.append(index)
        guard matchResult(chain: proposal, snapshot: snapshot) != nil else { return .rejected }
        return .updated(proposal)
    }

    func suggestedChain(snapshot: SugarWorkshopGameSnapshot) -> [Int]? {
        func search(_ chain: [Int]) -> [Int]? {
            if readiness(chain: chain, snapshot: snapshot) == .ready { return chain }
            guard let last = chain.last, chain.count < 8 else { return nil }
            for index in neighborIndices(of: last, snapshot: snapshot) where !chain.contains(index) {
                if case .updated(let next) = interpretTouch(index: index, chain: chain, snapshot: snapshot),
                   let result = search(next) { return result }
            }
            return nil
        }
        for index in snapshot.cells.indices {
            if case .updated(let first) = interpretTouch(index: index, chain: [], snapshot: snapshot),
               let result = search(first) { return result }
        }
        return nil
    }

    func commit(chain: [Int], snapshot: SugarWorkshopGameSnapshot) -> SugarWorkshopCommitResult? {
        guard snapshot.status == .playing, snapshot.movesRemaining > 0 else { return nil }
        guard let matched = matchResult(chain: chain, snapshot: snapshot) else { return nil }
        let remainingCount = snapshot.orders[matched.orderIndex].remaining.count
        guard isCommittable(length: chain.count, containsLocked: matched.containsLocked, remainingCount: remainingCount) else {
            return nil
        }
        var next = snapshot
        next.movesRemaining -= 1
        next.resolutionSerial += 1
        var fulfilled: [String] = []
        if matched.containsLocked {
            loosenLocks(chain: chain, snapshot: &next)
        } else {
            collect(chain: chain, orderIndex: matched.orderIndex, snapshot: &next, fulfilled: &fulfilled)
        }
        damageChocolate(chain: chain, snapshot: &next)
        transformTouched(chain: chain, snapshot: &next)
        applyGravity(&next)
        refill(&next)
        shiftConveyors(&next)
        applyGravity(&next)
        refill(&next)
        var rearranged = false
        if next.orders.allSatisfy(\.isFulfilled) {
            next.score += next.movesRemaining * 40
            next.status = .won
        } else if next.movesRemaining <= 0 {
            next.status = .lost
        } else {
            rearranged = ensurePlayable(&next)
        }
        return SugarWorkshopCommitResult(snapshot: next, fulfilledDessertIdentifiers: fulfilled, didRearrange: rearranged)
    }

    func stars(for snapshot: SugarWorkshopGameSnapshot) -> Int {
        guard snapshot.status == .won else { return 0 }
        let used = max(0, snapshot.moveLimit - snapshot.movesRemaining)
        if used <= snapshot.threeStarMaxMoves { return 3 }
        if used <= snapshot.twoStarMaxMoves { return 2 }
        return 1
    }

    func readiness(chain: [Int], snapshot: SugarWorkshopGameSnapshot) -> SugarWorkshopChainReadiness {
        guard chain.isEmpty == false else { return .empty }
        guard snapshot.status == .playing else { return .empty }
        guard let matched = matchResult(chain: chain, snapshot: snapshot) else { return .noMatchingOrder }
        let remainingCount = snapshot.orders[matched.orderIndex].remaining.count
        return isCommittable(length: chain.count, containsLocked: matched.containsLocked, remainingCount: remainingCount) ? .ready : .needsMoreCells
    }

    func outcome(from snapshot: SugarWorkshopGameSnapshot) -> SugarWorkshopMatchOutcome {
        SugarWorkshopMatchOutcome(
            levelIdentifier: snapshot.levelIdentifier,
            score: snapshot.score,
            stars: stars(for: snapshot),
            movesUsed: max(0, snapshot.moveLimit - snapshot.movesRemaining),
            movesRemaining: snapshot.movesRemaining,
            won: snapshot.status == .won,
            dessertIdentifiers: snapshot.orders.filter(\.isFulfilled).map(\.dessertIdentifier),
            collectedKindCounts: snapshot.collectedKindCounts
        )
    }

    private func loosenLocks(chain: [Int], snapshot: inout SugarWorkshopGameSnapshot) {
        for index in chain {
            guard var payload = snapshot.cells[index].payload else { continue }
            if payload.iceLayers > 0 {
                payload.iceLayers -= 1
            } else if payload.wrapLayers > 1 {
                payload.wrapLayers -= 1
            }
            snapshot.cells[index].payload = payload
        }
    }

    private func collect(chain: [Int], orderIndex: Int, snapshot: inout SugarWorkshopGameSnapshot, fulfilled: inout [String]) {
        for index in chain {
            guard let payload = snapshot.cells[index].payload else { continue }
            let points = payload.isWildcard ? 30 : payload.kind.collectionPoints
            snapshot.score += points
            snapshot.collectedKindCounts[payload.kind.rawValue, default: 0] += 1
            snapshot.cells[index].payload = nil
        }
        guard snapshot.orders.indices.contains(orderIndex) else { return }
        snapshot.orders[orderIndex].progressIndex += chain.count
        if snapshot.orders[orderIndex].progressIndex >= snapshot.orders[orderIndex].sequence.count {
            snapshot.orders[orderIndex].isFulfilled = true
            snapshot.score += 80 + 20 * snapshot.orders[orderIndex].sequence.count
            fulfilled.append(snapshot.orders[orderIndex].dessertIdentifier)
        }
    }

    private func ensurePlayable(_ snapshot: inout SugarWorkshopGameSnapshot) -> Bool {
        if hasAnyCommit(snapshot) { return false }
        _ = rearrange(&snapshot)
        if hasAnyCommit(snapshot) { return true }
        _ = forceStamp(&snapshot)
        return true
    }

    private func rearrange(_ snapshot: inout SugarWorkshopGameSnapshot) -> Bool {
        let indexes = snapshot.cells.indices.filter { snapshot.cells[$0].payload != nil }
        guard indexes.count > 1 else { return false }
        var payloads = indexes.compactMap { snapshot.cells[$0].payload }
        for _ in 0..<10 {
            payloads = shuffled(payloads, snapshot: &snapshot)
            for (offset, index) in indexes.enumerated() where offset < payloads.count {
                snapshot.cells[index].payload = payloads[offset]
            }
            if hasAnyCommit(snapshot) { return true }
        }
        return true
    }

    @discardableResult
    private func forceStamp(_ snapshot: inout SugarWorkshopGameSnapshot) -> Bool {
        guard let order = snapshot.orders.first(where: { $0.isFulfilled == false }) else { return false }
        let remaining = order.remaining
        guard remaining.isEmpty == false else { return false }
        let preferred = remaining.count
        let path = findPath(length: preferred, snapshot: snapshot, blocked: [])
            ?? findPath(length: min(2, preferred), snapshot: snapshot, blocked: [])
        guard let path, path.isEmpty == false else { return false }
        let kinds = Array(remaining.prefix(path.count))
        for (offset, index) in path.enumerated() where offset < kinds.count {
            snapshot.cells[index].payload = SugarWorkshopIngredientPayload(
                token: UUID(),
                kind: kinds[offset],
                iceLayers: 0,
                wrapLayers: 0,
                isWildcard: false
            )
        }
        return true
    }

    private func placeChocolate(count: Int, durability: Int, reserved: Set<Int>, snapshot: inout SugarWorkshopGameSnapshot) {
        var open = snapshot.cells.indices.filter { reserved.contains($0) == false }
        var cursor = SugarWorkshopSeededCursor(state: snapshot.randomState)
        for _ in 0..<count {
            guard open.isEmpty == false else { break }
            let pick = cursor.nextInt(open.count)
            let index = open.remove(at: pick)
            snapshot.cells[index].payload = nil
            snapshot.cells[index].chocolateDurability = max(1, durability)
        }
        snapshot.randomState = cursor.state == 0 ? 1 : cursor.state
    }

    private func placeLocks(frozen: Int, wrapped: Int, reserved: [Int], snapshot: inout SugarWorkshopGameSnapshot) {
        var frozenLeft = frozen
        var wrappedLeft = wrapped
        for index in reserved {
            guard var payload = snapshot.cells[index].payload else { continue }
            if frozenLeft > 0 && payload.iceLayers == 0 && payload.wrapLayers == 0 {
                payload.iceLayers = 1
                frozenLeft -= 1
            } else if wrappedLeft > 0 && payload.iceLayers == 0 && payload.wrapLayers == 0 {
                payload.wrapLayers = 2
                wrappedLeft -= 1
            }
            snapshot.cells[index].payload = payload
            if frozenLeft == 0 && wrappedLeft == 0 { break }
        }
    }

    private func placeExtras(configuration: SugarWorkshopLevelConfiguration, reserved: Set<Int>, snapshot: inout SugarWorkshopGameSnapshot) {
        var open = snapshot.cells.indices.filter { index in
            reserved.contains(index) == false && snapshot.cells[index].isChocolateBlock == false && snapshot.cells[index].payload != nil
        }
        func take() -> Int? {
            guard open.isEmpty == false else { return nil }
            var cursor = SugarWorkshopSeededCursor(state: snapshot.randomState)
            let pick = cursor.nextInt(open.count)
            snapshot.randomState = cursor.state == 0 ? 1 : cursor.state
            return open.remove(at: pick)
        }
        if configuration.wildcardCount > 0, let index = take(), var payload = snapshot.cells[index].payload {
            payload.isWildcard = true
            snapshot.cells[index].payload = payload
        }
        for _ in 0..<configuration.conveyorCount {
            if let index = take() {
                snapshot.cells[index].conveyorDirection = configuration.conveyorDirection
            }
        }
        let target = configuration.ingredientPool.first ?? .cream
        for _ in 0..<configuration.transformationCount {
            if let index = take() {
                snapshot.cells[index].transformationTarget = target
            }
        }
    }

    private func fillEmpty(_ snapshot: inout SugarWorkshopGameSnapshot) {
        for index in snapshot.cells.indices where snapshot.cells[index].payload == nil && snapshot.cells[index].isChocolateBlock == false {
            snapshot.cells[index].payload = SugarWorkshopIngredientPayload(
                token: UUID(),
                kind: pullKind(&snapshot),
                iceLayers: 0,
                wrapLayers: 0,
                isWildcard: false
            )
        }
    }

    private func pullKind(_ snapshot: inout SugarWorkshopGameSnapshot) -> SugarWorkshopKitchenIngredientIdentity {
        let pool = snapshot.ingredientPool.isEmpty ? [SugarWorkshopKitchenIngredientIdentity.strawberry] : snapshot.ingredientPool
        var cursor = SugarWorkshopSeededCursor(state: snapshot.randomState)
        let index = cursor.nextInt(pool.count)
        snapshot.randomState = cursor.state == 0 ? 1 : cursor.state
        return pool[index]
    }

    private func damageChocolate(chain: [Int], snapshot: inout SugarWorkshopGameSnapshot) {
        var hit = Set<Int>()
        for index in chain {
            for neighbor in neighborIndices(of: index, snapshot: snapshot) where snapshot.cells[neighbor].isChocolateBlock {
                hit.insert(neighbor)
            }
        }
        for index in hit {
            snapshot.cells[index].chocolateDurability = max(0, snapshot.cells[index].chocolateDurability - 1)
        }
    }

    private func transformTouched(chain: [Int], snapshot: inout SugarWorkshopGameSnapshot) {
        var touched = Set(chain)
        for index in chain {
            neighborIndices(of: index, snapshot: snapshot).forEach { touched.insert($0) }
        }
        for index in touched {
            guard let target = snapshot.cells[index].transformationTarget, var payload = snapshot.cells[index].payload else { continue }
            payload.kind = target
            snapshot.cells[index].payload = payload
        }
    }

    private func applyGravity(_ snapshot: inout SugarWorkshopGameSnapshot) {
        for column in 0..<snapshot.width {
            var segment: [Int] = []
            func flush() {
                let payloads = segment.compactMap { snapshot.cells[$0].payload }
                for (offset, index) in segment.enumerated() {
                    snapshot.cells[index].payload = offset < payloads.count ? payloads[offset] : nil
                }
                segment.removeAll()
            }
            for row in stride(from: snapshot.height - 1, through: 0, by: -1) {
                let index = row * snapshot.width + column
                if snapshot.cells[index].isChocolateBlock {
                    flush()
                } else {
                    segment.append(index)
                }
            }
            flush()
        }
    }

    private func refill(_ snapshot: inout SugarWorkshopGameSnapshot) {
        fillEmpty(&snapshot)
    }

    private func shiftConveyors(_ snapshot: inout SugarWorkshopGameSnapshot) {
        let original = snapshot.cells
        var intended: [Int: Int] = [:]
        for index in original.indices {
            guard let direction = original[index].conveyorDirection, original[index].payload != nil else { continue }
            guard let destination = steppedIndex(index, direction, snapshot: snapshot), original[destination].isChocolateBlock == false else { continue }
            intended[index] = destination
        }
        var accepted = Set(intended.keys)
        var changed = true
        while changed {
            changed = false
            var incoming: [Int: Int] = [:]
            for source in accepted {
                if let destination = intended[source] {
                    incoming[destination, default: 0] += 1
                }
            }
            let sources = Array(accepted)
            for source in sources where accepted.contains(source) {
                guard let destination = intended[source] else { continue }
                let jammed = (incoming[destination] ?? 0) != 1
                let occupied = original[destination].payload != nil
                let occupantLeaves = accepted.contains(destination)
                if jammed || (occupied && occupantLeaves == false) {
                    accepted.remove(source)
                    changed = true
                }
            }
        }
        guard accepted.isEmpty == false else { return }
        var payloads = original.map(\.payload)
        for source in accepted {
            payloads[source] = nil
        }
        for source in accepted {
            if let destination = intended[source] {
                payloads[destination] = original[source].payload
            }
        }
        for index in payloads.indices {
            snapshot.cells[index].payload = payloads[index]
        }
    }

    private func shuffled(_ values: [SugarWorkshopIngredientPayload], snapshot: inout SugarWorkshopGameSnapshot) -> [SugarWorkshopIngredientPayload] {
        var copy = values
        var cursor = SugarWorkshopSeededCursor(state: snapshot.randomState)
        if copy.count > 1 {
            for index in stride(from: copy.count - 1, through: 1, by: -1) {
                copy.swapAt(index, cursor.nextInt(index + 1))
            }
        }
        snapshot.randomState = cursor.state == 0 ? 1 : cursor.state
        return copy
    }

    private func hasAnyCommit(_ snapshot: SugarWorkshopGameSnapshot) -> Bool {
        for order in snapshot.orders.filter({ !$0.isFulfilled }).prefix(1) {
            let remaining = order.remaining
            guard remaining.isEmpty == false else { continue }
            for index in snapshot.cells.indices {
                if seek(index: index, step: 0, visited: [], inheritedLock: false, wildcardSpent: false, remaining: remaining, snapshot: snapshot) {
                    return true
                }
            }
        }
        return false
    }

    private func seek(
        index: Int,
        step: Int,
        visited: Set<Int>,
        inheritedLock: Bool,
        wildcardSpent: Bool,
        remaining: [SugarWorkshopKitchenIngredientIdentity],
        snapshot: SugarWorkshopGameSnapshot
    ) -> Bool {
        guard visited.contains(index) == false, step < remaining.count, let payload = snapshot.cells[index].payload else { return false }
        var spent = wildcardSpent
        if payload.kind != remaining[step] {
            if payload.isWildcard && spent == false {
                spent = true
            } else {
                return false
            }
        }
        let locked = inheritedLock || payload.isLocked
        let length = step + 1
        if isCommittable(length: length, containsLocked: locked, remainingCount: remaining.count) {
            return true
        }
        if length >= remaining.count { return false }
        var nextVisited = visited
        nextVisited.insert(index)
        for neighbor in neighborIndices(of: index, snapshot: snapshot) {
            if seek(index: neighbor, step: length, visited: nextVisited, inheritedLock: locked, wildcardSpent: spent, remaining: remaining, snapshot: snapshot) {
                return true
            }
        }
        return false
    }

    private func matchResult(chain: [Int], snapshot: SugarWorkshopGameSnapshot) -> (orderIndex: Int, containsLocked: Bool)? {
        guard chain.isEmpty == false, Set(chain).count == chain.count, chainIsAdjacent(chain, snapshot: snapshot) else { return nil }
        let payloads = chain.compactMap { snapshot.cells[$0].payload }
        guard payloads.count == chain.count else { return nil }
        for (orderIndex, order) in snapshot.orders.enumerated().filter({ !$0.element.isFulfilled }).prefix(1) {
            if let locked = prefixLocked(payloads, remaining: order.remaining) {
                return (orderIndex, locked)
            }
        }
        return nil
    }

    private func prefixLocked(_ payloads: [SugarWorkshopIngredientPayload], remaining: [SugarWorkshopKitchenIngredientIdentity]) -> Bool? {
        guard payloads.isEmpty == false, payloads.count <= remaining.count else { return nil }
        var spent = false
        var locked = false
        for (offset, payload) in payloads.enumerated() {
            locked = locked || payload.isLocked
            if payload.kind == remaining[offset] { continue }
            if payload.isWildcard && spent == false {
                spent = true
                continue
            }
            return nil
        }
        return locked
    }

    private func isCommittable(length: Int, containsLocked: Bool, remainingCount: Int) -> Bool {
        if containsLocked { return length >= 1 }
        return length == remainingCount
    }

    private func chainIsAdjacent(_ chain: [Int], snapshot: SugarWorkshopGameSnapshot) -> Bool {
        guard let first = chain.first, snapshot.cells.indices.contains(first) else { return false }
        guard chain.count > 1 else { return true }
        for offset in 1..<chain.count {
            if neighborIndices(of: chain[offset - 1], snapshot: snapshot).contains(chain[offset]) == false {
                return false
            }
        }
        return true
    }

    private func neighborIndices(of index: Int, snapshot: SugarWorkshopGameSnapshot) -> [Int] {
        let x = index % snapshot.width
        let y = index / snapshot.width
        let deltas: [(Int, Int)] = snapshot.allowsDiagonal
            ? [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)]
            : [(-1, 0), (1, 0), (0, -1), (0, 1)]
        return deltas.compactMap { dx, dy in
            let nx = x + dx
            let ny = y + dy
            guard nx >= 0, ny >= 0, nx < snapshot.width, ny < snapshot.height else { return nil }
            return ny * snapshot.width + nx
        }
    }

    private func steppedIndex(_ index: Int, _ direction: SugarWorkshopSlideDirection, snapshot: SugarWorkshopGameSnapshot) -> Int? {
        let x = index % snapshot.width + direction.columnDelta
        let y = index / snapshot.width + direction.rowDelta
        guard x >= 0, y >= 0, x < snapshot.width, y < snapshot.height else { return nil }
        return y * snapshot.width + x
    }

    private func findPath(length: Int, snapshot: SugarWorkshopGameSnapshot, blocked: Set<Int>) -> [Int]? {
        guard length > 0 else { return nil }
        for start in snapshot.cells.indices where blocked.contains(start) == false && snapshot.cells[start].isChocolateBlock == false {
            if let path = walk(current: [start], length: length, snapshot: snapshot, blocked: blocked) {
                return path
            }
        }
        return nil
    }

    private func walk(current: [Int], length: Int, snapshot: SugarWorkshopGameSnapshot, blocked: Set<Int>) -> [Int]? {
        if current.count == length { return current }
        guard let last = current.last else { return nil }
        for next in neighborIndices(of: last, snapshot: snapshot) {
            if current.contains(next) || blocked.contains(next) || snapshot.cells[next].isChocolateBlock { continue }
            if let found = walk(current: current + [next], length: length, snapshot: snapshot, blocked: blocked) {
                return found
            }
        }
        return nil
    }
}
