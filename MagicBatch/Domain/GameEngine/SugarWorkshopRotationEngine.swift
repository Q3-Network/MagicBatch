import Foundation

enum SugarWorkshopRotationDirection {
    case clockwise, counterclockwise
}

struct SugarWorkshopRotationTurn {
    let result: SugarWorkshopCommitResult
    let animationFrames: [SugarWorkshopGameSnapshot]
}

struct SugarWorkshopRotationEngine {
    func openingSnapshot(for configuration: SugarWorkshopLevelConfiguration) -> SugarWorkshopGameSnapshot {
        let pool = Array(configuration.ingredientPool.prefix(4))
        let available = pool.count >= 3 ? pool : [.strawberry, .cherry, .blueberry]
        let orders = configuration.orders.enumerated().map { index, order in
            let kind = available[index % available.count]
            return SugarWorkshopActiveDessertOrderProgress(identifier: order.identifier, title: order.title,
                sequence: Array(repeating: kind, count: 6), dessertIdentifier: order.dessertIdentifier,
                progressIndex: 0, isFulfilled: false)
        }
        var snapshot = SugarWorkshopGameSnapshot(schemaVersion: 2, levelIdentifier: configuration.identifier,
            width: configuration.width, height: configuration.height,
            cells: Array(repeating: .open(), count: configuration.width * configuration.height), orders: orders,
            movesRemaining: 18 + max(0, orders.count - 2) * 4, moveLimit: 18 + max(0, orders.count - 2) * 4,
            score: 0, allowsDiagonal: false, ingredientPool: available, status: .playing,
            collectedKindCounts: [:], randomState: configuration.seed, resolutionSerial: 0,
            threeStarMaxMoves: 10 + max(0, orders.count - 2) * 4,
            twoStarMaxMoves: 14 + max(0, orders.count - 2) * 4)
        regenerate(&snapshot)
        return snapshot
    }

    func square(start: Int, snapshot: SugarWorkshopGameSnapshot) -> [Int]? {
        guard snapshot.cells.indices.contains(start), start % snapshot.width < snapshot.width - 1,
              start / snapshot.width < snapshot.height - 1 else { return nil }
        return [start, start + 1, start + snapshot.width + 1, start + snapshot.width]
    }

    func square(containing index: Int, snapshot: SugarWorkshopGameSnapshot) -> [Int]? {
        guard snapshot.width >= 2, snapshot.height >= 2, snapshot.cells.indices.contains(index) else { return nil }
        let column = min(index % snapshot.width, snapshot.width - 2)
        let row = min(index / snapshot.width, snapshot.height - 2)
        return square(start: row * snapshot.width + column, snapshot: snapshot)
    }

    func suggestedMove(snapshot: SugarWorkshopGameSnapshot) -> (square: [Int], direction: SugarWorkshopRotationDirection)? {
        findMove(snapshot: snapshot, targetOnly: false)
    }

    private func findMove(snapshot: SugarWorkshopGameSnapshot, targetOnly: Bool) -> (square: [Int], direction: SugarWorkshopRotationDirection)? {
        let target = snapshot.orders.first(where: { !$0.isFulfilled })?.remaining.first
        var fallback: (square: [Int], direction: SugarWorkshopRotationDirection)?
        for start in snapshot.cells.indices {
            guard let square = square(start: start, snapshot: snapshot) else { continue }
            for direction: SugarWorkshopRotationDirection in [.clockwise, .counterclockwise] {
                var trial = snapshot
                rotate(square, direction: direction, in: &trial)
                let matches = matchingCells(trial)
                if !matches.isEmpty {
                    if matches.contains(where: { trial.cells[$0].payload?.kind == target }) { return (square, direction) }
                    if fallback == nil { fallback = (square, direction) }
                }
            }
        }
        return targetOnly ? nil : fallback
    }

    func prepareSavedGame(_ saved: SugarWorkshopGameSnapshot) -> SugarWorkshopGameSnapshot {
        guard saved.status == .playing, saved.orders.contains(where: { !$0.isFulfilled }),
              findMove(snapshot: saved, targetOnly: false) == nil else { return saved }
        var snapshot = saved
        reshuffleForTarget(&snapshot)
        snapshot.resolutionSerial += 1
        return snapshot
    }

    func turn(square: [Int], direction: SugarWorkshopRotationDirection, snapshot: SugarWorkshopGameSnapshot) -> SugarWorkshopCommitResult? {
        turnSequence(square: square, direction: direction, snapshot: snapshot)?.result
    }

    func turnSequence(square: [Int], direction: SugarWorkshopRotationDirection, snapshot: SugarWorkshopGameSnapshot) -> SugarWorkshopRotationTurn? {
        guard snapshot.status == .playing, snapshot.movesRemaining > 0,
              let start = square.first, self.square(start: start, snapshot: snapshot) == square else { return nil }
        var next = snapshot
        rotate(square, direction: direction, in: &next)
        var matches = matchingCells(next)
        guard !matches.isEmpty else { return nil }
        next.movesRemaining -= 1
        if matches.count >= 4 { next.movesRemaining = min(next.moveLimit, next.movesRemaining + 1) }
        next.resolutionSerial += 1
        var fulfilled: [String] = []
        let activeOrder = next.orders.firstIndex(where: { !$0.isFulfilled })
        var cascades = 0
        var frames: [SugarWorkshopGameSnapshot] = []
        while !matches.isEmpty && cascades < 12 {
            collect(matches, orderIndex: activeOrder, snapshot: &next, fulfilled: &fulfilled)
            frames.append(next)
            gravityAndRefill(&next)
            frames.append(next)
            matches = matchingCells(next)
            cascades += 1
        }
        var rearranged = false
        if next.orders.contains(where: { !$0.isFulfilled }) && next.movesRemaining > 0 &&
            (!matches.isEmpty || findMove(snapshot: next, targetOnly: false) == nil) {
            reshuffleForTarget(&next)
            frames.append(next)
            rearranged = true
        }
        if next.orders.allSatisfy(\.isFulfilled) {
            next.status = .won
            next.score += next.movesRemaining * 40
        } else if next.movesRemaining <= 0 {
            next.status = .lost
        }
        return SugarWorkshopRotationTurn(result: SugarWorkshopCommitResult(snapshot: next, fulfilledDessertIdentifiers: fulfilled, didRearrange: rearranged), animationFrames: frames)
    }

    func preview(square: [Int], direction: SugarWorkshopRotationDirection, snapshot: SugarWorkshopGameSnapshot) -> SugarWorkshopGameSnapshot {
        var result = snapshot
        rotate(square, direction: direction, in: &result)
        result.resolutionSerial += 1
        return result
    }

    private func rotate(_ square: [Int], direction: SugarWorkshopRotationDirection, in snapshot: inout SugarWorkshopGameSnapshot) {
        let values = square.map { snapshot.cells[$0].payload }
        for index in 0..<4 {
            let source = direction == .clockwise ? (index + 3) % 4 : (index + 1) % 4
            snapshot.cells[square[index]].payload = values[source]
        }
    }

    private func matchingCells(_ snapshot: SugarWorkshopGameSnapshot) -> Set<Int> {
        var result = Set<Int>()
        for row in 0..<snapshot.height {
            for col in 0..<snapshot.width {
                let index = row * snapshot.width + col
                guard let kind = snapshot.cells[index].payload?.kind else { continue }
                if col + 2 < snapshot.width, snapshot.cells[index + 1].payload?.kind == kind, snapshot.cells[index + 2].payload?.kind == kind {
                    result.formUnion([index, index + 1, index + 2])
                }
                if row + 2 < snapshot.height, snapshot.cells[index + snapshot.width].payload?.kind == kind, snapshot.cells[index + 2 * snapshot.width].payload?.kind == kind {
                    result.formUnion([index, index + snapshot.width, index + 2 * snapshot.width])
                }
                if col + 1 < snapshot.width, row + 1 < snapshot.height,
                   snapshot.cells[index + 1].payload?.kind == kind,
                   snapshot.cells[index + snapshot.width].payload?.kind == kind,
                   snapshot.cells[index + snapshot.width + 1].payload?.kind == kind {
                    result.formUnion([index, index + 1, index + snapshot.width, index + snapshot.width + 1])
                }
            }
        }
        return result
    }

    private func collect(_ matches: Set<Int>, orderIndex: Int?, snapshot: inout SugarWorkshopGameSnapshot, fulfilled: inout [String]) {
        let target = orderIndex.flatMap { snapshot.orders[$0].remaining.first }
        let targetCount = matches.reduce(0) { $0 + (snapshot.cells[$1].payload?.kind == target ? 1 : 0) }
        for index in matches {
            guard let payload = snapshot.cells[index].payload else { continue }
            snapshot.score += payload.kind.collectionPoints
            snapshot.collectedKindCounts[payload.kind.rawValue, default: 0] += 1
            snapshot.cells[index].payload = nil
        }
        if let orderIndex, !snapshot.orders[orderIndex].isFulfilled {
            snapshot.orders[orderIndex].progressIndex = min(snapshot.orders[orderIndex].sequence.count, snapshot.orders[orderIndex].progressIndex + targetCount)
            if snapshot.orders[orderIndex].remaining.isEmpty {
                snapshot.orders[orderIndex].isFulfilled = true
                snapshot.score += 100
                fulfilled.append(snapshot.orders[orderIndex].dessertIdentifier)
            }
        }
    }

    private func gravityAndRefill(_ snapshot: inout SugarWorkshopGameSnapshot) {
        for col in 0..<snapshot.width {
            let indexes = (0..<snapshot.height).reversed().map { $0 * snapshot.width + col }
            let payloads = indexes.compactMap { snapshot.cells[$0].payload }
            for (offset, index) in indexes.enumerated() {
                if offset < payloads.count {
                    snapshot.cells[index].payload = payloads[offset]
                } else {
                    let payload = newPayload(&snapshot)
                    snapshot.cells[index].payload = payload
                }
            }
        }
    }

    private func newPayload(_ snapshot: inout SugarWorkshopGameSnapshot) -> SugarWorkshopIngredientPayload {
        var seed = snapshot.randomState == 0 ? 0x9E3779B97F4A7C15 : snapshot.randomState
        seed ^= seed >> 12; seed ^= seed << 25; seed ^= seed >> 27
        snapshot.randomState = seed
        let index = Int((seed &* 2685821657736338717) % UInt64(snapshot.ingredientPool.count))
        return SugarWorkshopIngredientPayload(token: UUID(), kind: snapshot.ingredientPool[index], iceLayers: 0, wrapLayers: 0, isWildcard: false)
    }

    private func reshuffleForTarget(_ snapshot: inout SugarWorkshopGameSnapshot) {
        guard let target = snapshot.orders.first(where: { !$0.isFulfilled })?.remaining.first else { return }
        var payloads = snapshot.cells.compactMap(\.payload)
        guard payloads.count == snapshot.cells.count else { regenerate(&snapshot); return }
        var missing = max(0, 3 - payloads.filter { $0.kind == target }.count)
        for index in payloads.indices where missing > 0 && payloads[index].kind != target {
            payloads[index].kind = target
            missing -= 1
        }
        for _ in 0..<200 {
            for index in stride(from: payloads.count - 1, through: 1, by: -1) {
                var seed = snapshot.randomState == 0 ? 0x9E3779B97F4A7C15 : snapshot.randomState
                seed ^= seed >> 12; seed ^= seed << 25; seed ^= seed >> 27
                snapshot.randomState = seed
                let other = Int((seed &* 2685821657736338717) % UInt64(index + 1))
                payloads.swapAt(index, other)
            }
            for index in snapshot.cells.indices { snapshot.cells[index].payload = payloads[index] }
            if matchingCells(snapshot).isEmpty && findMove(snapshot: snapshot, targetOnly: true) != nil { return }
        }
        let original = payloads
        regenerate(&snapshot)
        var unused = original
        for index in snapshot.cells.indices {
            guard var replacement = snapshot.cells[index].payload else { continue }
            let choice = unused.firstIndex { $0.kind == replacement.kind } ?? 0
            guard !unused.isEmpty else { break }
            replacement.token = unused.remove(at: choice).token
            snapshot.cells[index].payload = replacement
        }
    }

    private func regenerate(_ snapshot: inout SugarWorkshopGameSnapshot) {
        if let target = snapshot.orders.first(where: { !$0.isFulfilled })?.remaining.first,
           !snapshot.ingredientPool.contains(target) {
            snapshot.ingredientPool.append(target)
        }
        for _ in 0..<1000 {
            snapshot.cells = Array(repeating: .open(), count: snapshot.width * snapshot.height)
            for index in snapshot.cells.indices {
                for _ in 0..<20 {
                    let payload = newPayload(&snapshot)
                    snapshot.cells[index].payload = payload
                    if matchingCells(snapshot).isEmpty { break }
                }
            }
            if matchingCells(snapshot).isEmpty && findMove(snapshot: snapshot, targetOnly: true) != nil { return }
        }
    }
}
