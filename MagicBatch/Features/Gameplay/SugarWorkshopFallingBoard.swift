import SwiftUI
import UIKit

struct SugarWorkshopMatchBoardLayoutMeasure {
    var size: CGSize
    var columns: Int
    var rows: Int
    var spacing: CGFloat = 4

    var cellSide: CGFloat {
        guard columns > 0, rows > 0, size.width > 1, size.height > 1 else { return 1 }
        let widthSide = (size.width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
        let heightSide = (size.height - spacing * CGFloat(rows - 1)) / CGFloat(rows)
        return max(1, min(widthSide, heightSide))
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
        guard columns > 0, rows > 0 else { return nil }
        let origin = originPoint
        let localX = location.x - origin.x
        let localY = location.y - origin.y
        let stride = cellSide + spacing
        guard stride > 0 else { return nil }
        let boardWidth = cellSide * CGFloat(columns) + spacing * CGFloat(max(columns - 1, 0))
        let boardHeight = cellSide * CGFloat(rows) + spacing * CGFloat(max(rows - 1, 0))
        guard localX >= -spacing, localY >= -spacing, localX <= boardWidth + spacing, localY <= boardHeight + spacing else { return nil }
        let column = min(max(Int(localX / stride), 0), columns - 1)
        let row = min(max(Int(localY / stride), 0), rows - 1)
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
    let readiness: SugarWorkshopChainReadiness
    let isResolving: Bool
    let onTouch: (Int?) -> Void
    let onRelease: () -> Void
    let onCancel: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    var body: some View {
        GeometryReader { geo in
            let metrics = SugarWorkshopMatchBoardLayoutMeasure(size: geo.size, columns: snapshot.width, rows: snapshot.height)
            ZStack {
                boardLayers(metrics: metrics)
                    .animation(SugarWorkshopInterfaceMotionScale.resolved(Animation.easeOut(duration: 0.18), reduceMotion: reduceMotion, calm: calmAnimation), value: snapshot.resolutionSerial)
                SugarWorkshopBoardTouchRelay(
                    isEnabled: isResolving == false,
                    onTouch: { onTouch(metrics.index(at: $0)) },
                    onRelease: onRelease,
                    onCancel: onCancel
                )
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityElement(children: .contain)
    }

    private func boardLayers(metrics: SugarWorkshopMatchBoardLayoutMeasure) -> some View {
        ZStack {
            ForEach(snapshot.cells.indices, id: \.self) { index in
                SugarWorkshopBoardCellBackground(cell: snapshot.cells[index], side: metrics.cellSide)
                    .position(metrics.center(index))
            }
            chainLink(metrics: metrics)
            ForEach(pieces) { piece in
                SugarWorkshopBoardPieceView(piece: piece, side: metrics.cellSide, isSelected: chain.contains(piece.index))
                    .position(metrics.center(piece.index))
            }
        }
    }

    @ViewBuilder
    private func chainLink(metrics: SugarWorkshopMatchBoardLayoutMeasure) -> some View {
        if chain.isEmpty == false {
            let tint = readiness == .ready
                ? SugarWorkshopColorPalette.raspberry
                : SugarWorkshopColorPalette.goldenCaramel
            Path { path in
                for (offset, index) in chain.enumerated() {
                    let point = metrics.center(index)
                    if offset == 0 {
                        path.move(to: point)
                    } else {
                        path.addLine(to: point)
                    }
                }
            }
            .stroke(tint.opacity(0.85), style: StrokeStyle(
                lineWidth: max(3, metrics.cellSide * 0.14),
                lineCap: .round,
                lineJoin: .round
            ))
            if let head = chain.last {
                Circle()
                    .fill(tint)
                    .frame(width: max(6, metrics.cellSide * 0.18), height: max(6, metrics.cellSide * 0.18))
                    .position(metrics.center(head))
            }
        }
    }

    private var pieces: [SugarWorkshopBoardPiece] {
        snapshot.cells.enumerated().compactMap { index, cell in
            guard let payload = cell.payload else { return nil }
            return SugarWorkshopBoardPiece(token: payload.token, index: index, payload: payload)
        }
    }
}

final class SugarWorkshopBoardTouchRelayView: UIView, UIGestureRecognizerDelegate {
    var onTouch: ((CGPoint) -> Void)?
    var onRelease: (() -> Void)?
    var onCancel: (() -> Void)?
    private let press = UILongPressGestureRecognizer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = false
        press.minimumPressDuration = 0
        press.allowableMovement = .greatestFiniteMagnitude
        press.cancelsTouchesInView = true
        press.delegate = self
        press.addTarget(self, action: #selector(followPress(_:)))
        addGestureRecognizer(press)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    func setEnabled(_ enabled: Bool) {
        if press.isEnabled != enabled { press.isEnabled = enabled }
    }

    @objc func followPress(_ recognizer: UILongPressGestureRecognizer) {
        let point = recognizer.location(in: self)
        switch recognizer.state {
        case .began, .changed:
            onTouch?(point)
        case .ended:
            onRelease?()
        case .cancelled, .failed:
            onCancel?()
        default:
            break
        }
    }

    nonisolated func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        false
    }
}

struct SugarWorkshopBoardTouchRelay: UIViewRepresentable {
    var isEnabled: Bool
    var onTouch: (CGPoint) -> Void
    var onRelease: () -> Void
    var onCancel: () -> Void

    func makeUIView(context: Context) -> SugarWorkshopBoardTouchRelayView {
        let view = SugarWorkshopBoardTouchRelayView()
        view.onTouch = onTouch
        view.onRelease = onRelease
        view.onCancel = onCancel
        view.setEnabled(isEnabled)
        return view
    }

    func updateUIView(_ uiView: SugarWorkshopBoardTouchRelayView, context: Context) {
        uiView.onTouch = onTouch
        uiView.onRelease = onRelease
        uiView.onCancel = onCancel
        uiView.setEnabled(isEnabled)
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
            } else if let image = SugarWorkshopAssetProvider.bundledImage(named: "Game Cell") {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: side, height: side)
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
        let showsCode = side >= 34
        let art = showsCode ? side * 0.52 : side * 0.72
        return ZStack {
            if isSelected, let image = SugarWorkshopAssetProvider.bundledImage(named: "Selected Cell") {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: side, height: side)
            } else if isSelected {
                RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.boardCell, style: .continuous)
                    .fill(SugarWorkshopSemanticColor.boardCellSelected)
                    .frame(width: side * 0.92, height: side * 0.92)
            }
            VStack(spacing: 0) {
                SugarWorkshopAssetProvider.ingredientSlot(piece.payload.kind, width: art, height: art, isSelected: isSelected, isEnabled: piece.payload.isLocked == false)
                if showsCode {
                    Text(piece.payload.kind.shortCode)
                        .font(SugarWorkshopTypography.ingredientCode())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
        }
        .frame(width: side, height: side)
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
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            SugarWorkshopSemanticColor.primaryText.opacity(0.28)
                .ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                    Text(topic.title).font(SugarWorkshopTypography.titleSection()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    Text(topic.explanation).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText).fixedSize(horizontal: false, vertical: true)
                    Text("Tap this game formula in order.").font(SugarWorkshopTypography.labelCompact()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    SugarWorkshopCoachSequence(sequence: sequence, progress: progress, onTap: onTap)
                    SugarWorkshopSecondaryButton(title: "Continue to board", action: onContinue)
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
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
