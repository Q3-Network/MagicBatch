import SwiftUI
import SpriteKit
import UIKit

struct SugarWorkshopSpriteBoard: UIViewRepresentable {
    let snapshot: SugarWorkshopGameSnapshot
    let chain: [Int]
    let hint: Int?
    let enabled: Bool
    let calm: Bool
    let onTouch: (Int?, Bool) -> Void
    let onRelease: () -> Void
    let onCancel: () -> Void

    func makeUIView(context: Context) -> SKView {
        let view = SKView()
        view.allowsTransparency = true
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false
        let scene = SugarWorkshopBoardScene(size: CGSize(width: 300, height: 300))
        scene.scaleMode = .resizeFill
        scene.backgroundColor = .clear
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ view: SKView, context: Context) {
        guard let scene = view.scene as? SugarWorkshopBoardScene else { return }
        scene.onTouch = onTouch
        scene.onRelease = onRelease
        scene.onCancel = onCancel
        scene.enabled = enabled
        scene.calm = calm
        scene.update(snapshot: snapshot, chain: chain, hint: hint)
    }
}

final class SugarWorkshopBoardScene: SKScene {
    var onTouch: ((Int?, Bool) -> Void)?
    var onRelease: (() -> Void)?
    var onCancel: (() -> Void)?
    var enabled = true
    var calm = false
    private var snapshot: SugarWorkshopGameSnapshot?
    private var selected: [Int] = []
    private var hinted: Int?
    private var lastTouchIndex: Int?
    private var lastTouchPoint: CGPoint?
    private var cells: [SKShapeNode] = []
    private var pieces: [UUID: SKNode] = [:]
    private var pieceKinds: [UUID: SugarWorkshopKitchenIngredientIdentity] = [:]
    private let selectionOutline = SKSpriteNode()
    private var textures: [String: SKTexture] = [:]

    override func didMove(to view: SKView) {
        selectionOutline.zPosition = 10
        selectionOutline.isHidden = true
        addChild(selectionOutline)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        rebuild()
    }

    func update(snapshot newSnapshot: SugarWorkshopGameSnapshot, chain: [Int], hint: Int?) {
        let changedBoard = snapshot?.cells != newSnapshot.cells || snapshot?.width != newSnapshot.width || snapshot?.height != newSnapshot.height
        let changedSelection = selected != chain || hinted != hint
        snapshot = newSnapshot
        selected = chain
        hinted = hint
        if changedBoard { renderBoard(animated: !calm) }
        if changedBoard || changedSelection { renderSelection() }
    }

    private func rebuild() {
        cells.forEach { $0.removeFromParent() }
        cells.removeAll()
        pieces.values.forEach { $0.removeFromParent() }
        pieces.removeAll()
        pieceKinds.removeAll()
        renderBoard(animated: false)
        renderSelection()
    }

    private var cellSide: CGFloat {
        guard let snapshot, snapshot.width > 0, snapshot.height > 0 else { return 1 }
        return max(1, min(size.width / CGFloat(snapshot.width), size.height / CGFloat(snapshot.height)))
    }

    private func center(_ index: Int, snapshot: SugarWorkshopGameSnapshot) -> CGPoint {
        let cell = cellSide
        let width = CGFloat(snapshot.width) * cell
        let height = CGFloat(snapshot.height) * cell
        return CGPoint(x: (size.width - width) / 2 + (CGFloat(index % snapshot.width) + 0.5) * cell,
                       y: (size.height + height) / 2 - (CGFloat(index / snapshot.width) + 0.5) * cell)
    }

    private func index(at point: CGPoint) -> Int? {
        guard let snapshot, cellSide > 1 else { return nil }
        let left = (size.width - CGFloat(snapshot.width) * cellSide) / 2
        let top = (size.height + CGFloat(snapshot.height) * cellSide) / 2
        let x = point.x - left
        let y = top - point.y
        guard x >= 0, y >= 0, x < CGFloat(snapshot.width) * cellSide, y < CGFloat(snapshot.height) * cellSide else { return nil }
        return Int(y / cellSide) * snapshot.width + Int(x / cellSide)
    }

    private func renderBoard(animated: Bool) {
        guard let snapshot, size.width > 1, size.height > 1 else { return }
        if cells.count != snapshot.cells.count {
            cells.forEach { $0.removeFromParent() }
            cells = snapshot.cells.map { _ in
                let node = SKShapeNode(rectOf: CGSize(width: cellSide * 0.88, height: cellSide * 0.88), cornerRadius: cellSide * 0.21)
                node.lineWidth = max(2, cellSide * 0.055)
                node.zPosition = 0
                addChild(node)
                return node
            }
        }
        let active = Set(snapshot.cells.compactMap { $0.payload?.token })
        for (id, node) in Array(pieces) where !active.contains(id) {
            pieces.removeValue(forKey: id)
            pieceKinds.removeValue(forKey: id)
            if animated {
                node.run(.sequence([.group([.scale(to: 1.3, duration: 0.16), .fadeOut(withDuration: 0.16)]), .removeFromParent()]))
            } else { node.removeFromParent() }
        }
        var newPiecesPerColumn = Array(repeating: 0, count: snapshot.width)
        for (index, cell) in snapshot.cells.enumerated() {
            if let payload = cell.payload,
               pieces[payload.token] == nil || pieceKinds[payload.token] != payload.kind {
                newPiecesPerColumn[index % snapshot.width] += 1
            }
        }
        var newPiecesSeen = Array(repeating: 0, count: snapshot.width)
        for (index, cell) in snapshot.cells.enumerated() {
            let center = center(index, snapshot: snapshot)
            let tile = cells[index]
            tile.position = center
            tile.fillColor = tileColor(index: index, blocked: cell.isChocolateBlock)
            tile.strokeColor = UIColor(red: 1, green: 0.78, blue: 0.34, alpha: 1)
            tile.removeAllChildren()
            addTileDetails(to: tile, blocked: cell.isChocolateBlock)
            if cell.isChocolateBlock { addBadge("🍫\(cell.chocolateDurability)", to: tile, y: 0) }
            if let direction = cell.conveyorDirection { addBadge(direction.marker, to: tile, y: cellSide * 0.27) }
            if cell.transformationTarget != nil { addBadge("↻", to: tile, y: -cellSide * 0.29) }
            guard let payload = cell.payload else { continue }
            if let existing = pieces[payload.token], pieceKinds[payload.token] != payload.kind {
                existing.removeFromParent()
                pieces.removeValue(forKey: payload.token)
                pieceKinds.removeValue(forKey: payload.token)
            }
            let node: SKNode
            if let existing = pieces[payload.token] {
                node = existing
                if animated && existing.position != center {
                    existing.removeAction(forKey: "move")
                    let move = SKAction.move(to: center, duration: 0.34)
                    move.timingMode = .easeOut
                    existing.run(move, withKey: "move")
                } else { existing.position = center }
            } else {
                node = makePiece(payload)
                let column = index % snapshot.width
                let boardTop = (size.height + CGFloat(snapshot.height) * cellSide) / 2
                let startingRow = newPiecesPerColumn[column] - newPiecesSeen[column]
                newPiecesSeen[column] += 1
                node.position = animated ? CGPoint(x: center.x, y: boardTop + (CGFloat(startingRow) - 0.5) * cellSide) : center
                node.zPosition = 3
                addChild(node)
                pieces[payload.token] = node
                pieceKinds[payload.token] = payload.kind
                if animated {
                    let fall = SKAction.move(to: center, duration: 0.4)
                    fall.timingMode = .easeOut
                    node.run(fall, withKey: "move")
                }
            }
            node.childNode(withName: "badge")?.removeFromParent()
            let badge = payload.iceLayers > 0 ? "🧊" : (payload.wrapLayers > 1 ? "🎁" : (payload.isWildcard ? "✨" : ""))
            if !badge.isEmpty { addBadge(badge, to: node, y: cellSide * 0.27, name: "badge") }
        }
    }

    private func tileColor(index: Int, blocked: Bool) -> UIColor {
        if blocked { return UIColor(red: 0.38, green: 0.16, blue: 0.17, alpha: 1) }
        let palette = [
            UIColor(red: 0.88, green: 0.27, blue: 0.46, alpha: 1),
            UIColor(red: 0.70, green: 0.30, blue: 0.57, alpha: 1),
            UIColor(red: 0.96, green: 0.40, blue: 0.46, alpha: 1),
            UIColor(red: 0.65, green: 0.33, blue: 0.62, alpha: 1)
        ]
        return palette[index % palette.count]
    }

    private func addTileDetails(to tile: SKShapeNode, blocked: Bool) {
        let shadow = SKShapeNode(rectOf: CGSize(width: cellSide * 0.9, height: cellSide * 0.9), cornerRadius: cellSide * 0.21)
        shadow.position.y = -cellSide * 0.045
        shadow.fillColor = UIColor(red: 0.59, green: 0.22, blue: 0.12, alpha: 0.75)
        shadow.strokeColor = .clear
        shadow.zPosition = -1
        tile.addChild(shadow)
        let inset = SKShapeNode(rectOf: CGSize(width: cellSide * 0.76, height: cellSide * 0.76), cornerRadius: cellSide * 0.16)
        inset.fillColor = blocked ? .clear : UIColor(white: 1, alpha: 0.06)
        inset.strokeColor = UIColor(white: 1, alpha: 0.48)
        inset.lineWidth = max(1, cellSide * 0.018)
        inset.zPosition = 1
        tile.addChild(inset)
        let shine = SKShapeNode(ellipseOf: CGSize(width: cellSide * 0.25, height: cellSide * 0.07))
        shine.fillColor = UIColor(white: 1, alpha: 0.68)
        shine.strokeColor = .clear
        shine.zRotation = 0.35
        shine.position = CGPoint(x: -cellSide * 0.22, y: cellSide * 0.28)
        shine.zPosition = 1
        tile.addChild(shine)
    }

    private func makePiece(_ payload: SugarWorkshopIngredientPayload) -> SKNode {
        let name = payload.kind.assetCatalogName
        if let image = SugarWorkshopAssetProvider.bundledImage(named: name) {
            let texture: SKTexture
            if let cached = textures[name] { texture = cached }
            else { texture = SKTexture(image: image); textures[name] = texture }
            return SKSpriteNode(texture: texture, size: CGSize(width: cellSide * 0.76, height: cellSide * 0.76))
        }
        let label = SKLabelNode(text: payload.kind.emojiFallback)
        label.fontSize = cellSide * 0.56
        label.verticalAlignmentMode = .center
        return label
    }

    private func addBadge(_ text: String, to node: SKNode, y: CGFloat, name: String? = nil) {
        let label = SKLabelNode(text: text)
        label.name = name
        label.fontSize = max(11, cellSide * 0.24)
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: cellSide * 0.26, y: y)
        label.zPosition = 5
        node.addChild(label)
    }

    private func renderSelection() {
        guard let snapshot else { return }
        if selected.count == 4, let first = selected.first, snapshot.cells.indices.contains(first) {
            let centerPoint = center(first, snapshot: snapshot)
            let strokeWidth = max(3, cellSide * 0.045)
            let proposed = CGRect(x: centerPoint.x - cellSide * 0.48, y: centerPoint.y - cellSide * 1.48, width: cellSide * 1.96, height: cellSide * 1.96)
            let bounds = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            let rect = proposed.intersection(bounds)
            if !rect.isNull && !rect.isEmpty {
                let format = UIGraphicsImageRendererFormat()
                format.opaque = false
                format.scale = view?.contentScaleFactor ?? 2
                let image = UIGraphicsImageRenderer(size: rect.size, format: format).image { _ in
                    let path = UIBezierPath(roundedRect: CGRect(origin: .zero, size: rect.size).insetBy(dx: strokeWidth / 2 + 1, dy: strokeWidth / 2 + 1), cornerRadius: cellSide * 0.22)
                    path.lineWidth = strokeWidth
                    UIColor(red: 1, green: 0.90, blue: 0.48, alpha: 0.95).setStroke()
                    path.stroke()
                }
                selectionOutline.texture = SKTexture(image: image)
                selectionOutline.size = rect.size
                selectionOutline.position = CGPoint(x: rect.midX, y: rect.midY)
                selectionOutline.isHidden = false
            } else {
                selectionOutline.isHidden = true
            }
        } else {
            selectionOutline.isHidden = true
        }
        for (index, cell) in cells.enumerated() {
            let isSelected = selected.contains(index)
            let isHint = hinted == index
            cell.lineWidth = isSelected || isHint ? max(4, cellSide * 0.075) : max(2, cellSide * 0.055)
            cell.strokeColor = isSelected ? UIColor.white : (isHint ? UIColor.systemYellow : UIColor(red: 1, green: 0.78, blue: 0.34, alpha: 1))
            cell.fillColor = isSelected && !snapshot.cells[index].isChocolateBlock
                ? UIColor(red: 1, green: 0.53, blue: 0.62, alpha: 1)
                : tileColor(index: index, blocked: snapshot.cells[index].isChocolateBlock)
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled, let touch = touches.first else { return }
        let point = touch.location(in: self)
        let index = index(at: point)
        lastTouchPoint = point
        lastTouchIndex = index
        onTouch?(index, true)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled, let touch = touches.first else { return }
        let point = touch.location(in: self)
        let previous = lastTouchPoint ?? point
        let distance = hypot(point.x - previous.x, point.y - previous.y)
        let steps = max(1, Int(ceil(distance / max(cellSide * 0.3, 1))))
        for step in 1...steps {
            let fraction = CGFloat(step) / CGFloat(steps)
            let sample = CGPoint(x: previous.x + (point.x - previous.x) * fraction, y: previous.y + (point.y - previous.y) * fraction)
            let index = index(at: sample)
            guard index != lastTouchIndex else { continue }
            lastTouchIndex = index
            onTouch?(index, false)
        }
        lastTouchPoint = point
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled else { return }
        lastTouchIndex = nil
        lastTouchPoint = nil
        onRelease?()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        lastTouchIndex = nil
        lastTouchPoint = nil
        onCancel?()
    }
}
