import SwiftUI
import UIKit

struct SugarWorkshopMatchBoardLayoutMeasure {
    var size: CGSize
    var columns: Int
    var rows: Int
    var spacing: CGFloat = 4

    var cellSide: CGFloat {
        let span = min(size.width, size.height)
        let gaps = spacing * CGFloat(max(columns - 1, 0))
        return max(8, (span - gaps) / CGFloat(max(columns, 1)))
    }

    func center(_ index: Int) -> CGPoint {
        let column = index % max(columns, 1)
        let row = index / max(columns, 1)
        let origin = originPoint
        return CGPoint(
            x: origin.x + CGFloat(column) * (cellSide + spacing) + cellSide / 2,
            y: origin.y + CGFloat(row) * (cellSide + spacing) + cellSide / 2
        )
    }

    func index(at location: CGPoint) -> Int? {
        let origin = originPoint
        let localX = location.x - origin.x
        let localY = location.y - origin.y
        let stride = cellSide + spacing
        guard localX >= 0, localY >= 0 else { return nil }
        let column = Int(localX / stride)
        let row = Int(localY / stride)
        guard column >= 0, row >= 0, column < columns, row < rows else { return nil }
        let withinX = localX - CGFloat(column) * stride
        let withinY = localY - CGFloat(row) * stride
        guard withinX <= cellSide, withinY <= cellSide else { return nil }
        return row * columns + column
    }

    private var originPoint: CGPoint {
        let boardWidth = cellSide * CGFloat(columns) + spacing * CGFloat(max(columns - 1, 0))
        let boardHeight = cellSide * CGFloat(rows) + spacing * CGFloat(max(rows - 1, 0))
        return CGPoint(x: (size.width - boardWidth) / 2, y: (size.height - boardHeight) / 2)
    }
}

struct SugarWorkshopFallingBoard: View {
    let snapshot: SugarWorkshopGameSnapshot
    let chain: [Int]
    let isResolving: Bool
    let onTouch: (Int?) -> Void
    let onRelease: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    var body: some View {
        GeometryReader { geo in
            let metrics = SugarWorkshopMatchBoardLayoutMeasure(size: geo.size, columns: snapshot.width, rows: snapshot.height)
            boardLayers(metrics: metrics)
                .frame(width: geo.size.width, height: geo.size.height)
                .contentShape(Rectangle())
                .gesture(boardGesture(metrics: metrics))
                .animation(SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.boardResolve, reduceMotion: reduceMotion, calm: calmAnimation), value: snapshot.resolutionSerial)
        }
        .allowsHitTesting(isResolving == false)
        .accessibilityElement(children: .contain)
    }

    private func boardLayers(metrics: SugarWorkshopMatchBoardLayoutMeasure) -> some View {
        ZStack {
            ForEach(snapshot.cells.indices, id: \.self) { index in
                SugarWorkshopBoardCellBackground(cell: snapshot.cells[index], side: metrics.cellSide)
                    .position(metrics.center(index))
            }
            ForEach(pieces) { piece in
                SugarWorkshopBoardPieceView(piece: piece, side: metrics.cellSide, isSelected: chain.contains(piece.index))
                    .position(metrics.center(piece.index))
            }
        }
    }

    private func boardGesture(metrics: SugarWorkshopMatchBoardLayoutMeasure) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in onTouch(metrics.index(at: value.location)) }
            .onEnded { _ in onRelease() }
    }

    private var pieces: [SugarWorkshopBoardPiece] {
        snapshot.cells.enumerated().compactMap { index, cell in
            guard let payload = cell.payload else { return nil }
            return SugarWorkshopBoardPiece(token: payload.token, index: index, payload: payload)
        }
    }
}

struct SugarWorkshopBoardPiece: Identifiable {
    var token: UUID
    var index: Int
    var payload: SugarWorkshopIngredientPayload
    var id: UUID { token }
}

struct SugarWorkshopBoardCellBackground: View {
    let cell: SugarWorkshopMatchBoardCellCondition
    let side: CGFloat

    var body: some View {
        ZStack {
            if cell.isChocolateBlock {
                RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.boardCell, style: .continuous)
                    .fill(SugarWorkshopSemanticColor.obstacleSurface)
            } else if SugarWorkshopAssetProvider.bundledImage(named: "Game Cell") != nil {
                SugarWorkshopFittedCatalogImage(assetCatalogName: "Game Cell", height: side, contentMode: .fill)
                    .frame(width: side, height: side)
                    .clipShape(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.boardCell, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.boardCell, style: .continuous)
                    .fill(SugarWorkshopSemanticColor.boardCell)
            }
        }
        .frame(width: side, height: side)
        .overlay(markers)
    }

    @ViewBuilder
    private var markers: some View {
        VStack {
            HStack {
                if let direction = cell.conveyorDirection {
                    Text(direction.marker).font(SugarWorkshopTypography.captionQuiet())
                }
                Spacer()
                if cell.transformationTarget != nil {
                    Text("🔁").font(SugarWorkshopTypography.captionQuiet())
                }
            }
            Spacer()
            if cell.isChocolateBlock {
                Text("\(cell.chocolateDurability)")
                    .font(SugarWorkshopTypography.labelCompact())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            }
        }
        .padding(3)
    }
}

struct SugarWorkshopBoardPieceView: View {
    let piece: SugarWorkshopBoardPiece
    let side: CGFloat
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 0) {
            SugarWorkshopAssetProvider.ingredientSlot(piece.payload.kind, width: side * 0.62, height: side * 0.62, isSelected: isSelected, isEnabled: piece.payload.isLocked == false)
            Text(piece.payload.kind.shortCode)
                .font(SugarWorkshopTypography.ingredientCode())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
        }
        .frame(width: side, height: side)
        .background(
            Group {
                if isSelected, SugarWorkshopAssetProvider.bundledImage(named: "Selected Cell") != nil {
                    SugarWorkshopFittedCatalogImage(assetCatalogName: "Selected Cell", height: side, contentMode: .fill)
                        .frame(width: side, height: side)
                        .clipShape(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.boardCell, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.boardCell, style: .continuous)
                        .fill(isSelected ? SugarWorkshopSemanticColor.boardCellSelected : Color.clear)
                }
            }
        )
        .overlay(alignment: .topLeading) { badge }
        .accessibilityLabel(piece.payload.kind.displayName)
    }

    @ViewBuilder
    private var badge: some View {
        HStack(spacing: 0) {
            if piece.payload.iceLayers > 0 { Text("🧊").font(.system(size: 10)) }
            if piece.payload.wrapLayers > 1 { Text("🎁").font(.system(size: 10)) }
            if piece.payload.isWildcard { Text("✨").font(.system(size: 10)) }
        }
    }
}

struct SugarWorkshopMechanicCoach: View {
    let topic: SugarWorkshopMechanicTopic
    let sequence: [SugarWorkshopKitchenIngredientIdentity]
    let progress: Int
    let onTap: (SugarWorkshopKitchenIngredientIdentity) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            Text(topic.title).font(SugarWorkshopTypography.titleSection()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Text(topic.explanation).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText).fixedSize(horizontal: false, vertical: true)
            Text("Tap this game formula in order.").font(SugarWorkshopTypography.labelCompact()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            SugarWorkshopCoachSequence(sequence: sequence, progress: progress, onTap: onTap)
        }
        .padding(SugarWorkshopSpacing.expansive)
        .background(
            SugarWorkshopCatalogPlate(
                assetCatalogName: "Popup Frame",
                fallback: SugarWorkshopSemanticColor.screenBackground,
                topFraction: 0.18,
                bottomFraction: 0.16,
                sideFraction: 0.12
            )
        )
        .padding(SugarWorkshopSpacing.comfortable)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SugarWorkshopSemanticColor.primaryText.opacity(0.28).ignoresSafeArea())
    }
}

struct SugarWorkshopCoachSequence: View {
    let sequence: [SugarWorkshopKitchenIngredientIdentity]
    let progress: Int
    let onTap: (SugarWorkshopKitchenIngredientIdentity) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: SugarWorkshopSpacing.regular) {
                Color.clear.frame(width: SugarWorkshopSpacing.expansive)
                ForEach(Array(sequence.enumerated()), id: \.offset) { index, kind in
                    Button(action: { onTap(kind) }) {
                        VStack {
                            SugarWorkshopAssetProvider.ingredientSlot(kind, width: 44, height: 44, isSelected: index == progress)
                            Text(kind.displayName)
                                .font(SugarWorkshopTypography.captionQuiet())
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .opacity(index < progress ? 0.4 : 1)
                    }
                    .buttonStyle(SugarWorkshopPrimarySectionTabPressStyle())
                }
                Color.clear.frame(width: SugarWorkshopSpacing.expansive)
            }
        }
        .padding(.horizontal, -SugarWorkshopSpacing.expansive)
    }
}
