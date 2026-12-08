import SwiftUI
import Combine

final class SugarWorkshopActiveMatchPresenter: ObservableObject {
    @Published var snapshot: SugarWorkshopGameSnapshot?
    @Published var visualSnapshot: SugarWorkshopGameSnapshot?
    @Published var chain: [Int] = []
    @Published var readiness: SugarWorkshopChainReadiness = .empty
    @Published var isResolving = false
    @Published var note = ""
    @Published var hintIndex: Int?
    @Published var hintDirection: SugarWorkshopRotationDirection?
    @Published var celebration = false
    @Published var showResults = false
    @Published var showCoach = false
    @Published var failure = ""
    @Published var coachProgress = 0
    private var topic: SugarWorkshopMechanicTopic?
    private let engine = SugarWorkshopRotationEngine()
    private var container: SugarWorkshopRuntimeDependencyGraph?
    private var attachedLevel: Int?
    private var recordedTerminal = false
    private let hintsPerAttempt = 3

    var hintsRemaining: Int { max(0, snapshot?.hintsRemaining ?? hintsPerAttempt) }

    func attach(_ container: SugarWorkshopRuntimeDependencyGraph, levelIdentifier: Int) {
        guard attachedLevel != levelIdentifier || snapshot == nil || snapshot?.status != .playing else { return }
        recordedTerminal = false
        celebration = false
        showResults = false
        visualSnapshot = nil
        hintIndex = nil
        hintDirection = nil
        note = ""
        chain = []
        readiness = .empty
        self.container = container
        attachedLevel = levelIdentifier
        guard let configuration = SugarWorkshopLevelCatalog.configuration(for: levelIdentifier) else { return }
        if let saved = try? container.matches?.load(), saved.levelIdentifier == levelIdentifier, saved.status == .playing, saved.schemaVersion == 2 {
            snapshot = engine.prepareSavedGame(saved)
            if snapshot != saved { persist() }
        } else {
            var newGame = engine.openingSnapshot(for: configuration)
            let ranks = container.preferences.upgradeRanks
            let extraMoves = SugarWorkshopUpgradeWallet.moveRank(ranks)
            let starBonus = SugarWorkshopUpgradeWallet.starRank(ranks)
            newGame.movesRemaining += extraMoves
            newGame.moveLimit += extraMoves
            newGame.threeStarMaxMoves += starBonus
            newGame.twoStarMaxMoves += starBonus
            snapshot = newGame
            persist()
        }
    }

    func touch(_ index: Int?, starting: Bool) {
        guard starting, !isResolving, let snapshot, let index else { return }
        hintIndex = nil
        hintDirection = nil
        guard let square = engine.square(containing: index, snapshot: snapshot) else {
            chain = []
            note = "Tap a sweet to select a 2×2 square."
            return
        }
        chain = square
        note = "Choose a direction to mix these four sweets."
        SugarWorkshopHapticFeedback.playSelection(enabled: container?.applicationState.hapticFeedbackEnabled ?? false)
    }

    func abandonStroke() { chain = [] }

    func clearChain() {
        chain = []
        hintIndex = nil
        hintDirection = nil
        note = ""
    }

    func showHint() {
        guard let snapshot, !isResolving else { return }
        guard hintDirection == nil else { return }
        guard hintsRemaining > 0 else {
            note = "No hints left for this attempt."
            return
        }
        guard let move = engine.suggestedMove(snapshot: snapshot) else {
            chain = []
            note = "No move available."
            return
        }
        chain = move.square
        hintIndex = move.square.first
        hintDirection = move.direction
        let remaining = hintsRemaining - 1
        self.snapshot?.hintsRemaining = remaining
        persist()
        note = move.direction == .clockwise ? "Try turning right ↻" : "Try turning left ↺"
    }

    func selectedCount(for order: SugarWorkshopActiveDessertOrderProgress) -> Int { 0 }

    var guidance: String {
        if !note.isEmpty { return note }
        return "Tap a sweet to select 2×2, then mix."
    }

    func release(reduceMotion: Bool, calm: Bool) { }

    func mix(_ direction: SugarWorkshopRotationDirection, reduceMotion: Bool, calm: Bool) {
        guard !isResolving, let current = snapshot, !chain.isEmpty else { return }
        let square = chain
        hintIndex = nil
        hintDirection = nil
        let turn = engine.turnSequence(square: square, direction: direction, snapshot: current)
        isResolving = true
        visualSnapshot = engine.preview(square: square, direction: direction, snapshot: current)
        note = turn == nil ? "No match — the sweets return. No move spent." : "Sweet mix!"
        let delay: UInt64 = (reduceMotion || calm) ? 50_000_000 : 370_000_000
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: delay)
            guard !Task.isCancelled else { return }
            guard let turn else {
                visualSnapshot = nil
                SugarWorkshopHapticFeedback.playWarning(enabled: container?.applicationState.hapticFeedbackEnabled ?? false)
                try? await Task.sleep(nanoseconds: delay)
                isResolving = false
                return
            }
            chain = []
            for (index, frame) in turn.animationFrames.enumerated() {
                let isRearrangement = turn.result.didRearrange && index == turn.animationFrames.count - 1
                if isRearrangement { note = "No moves left — mixing the board!" }
                visualSnapshot = frame
                let frameDelay: UInt64 = (reduceMotion || calm) ? 30_000_000 : (isRearrangement || !index.isMultiple(of: 2) ? 420_000_000 : 180_000_000)
                try? await Task.sleep(nanoseconds: frameDelay)
            }
            let result = turn.result
            snapshot = result.snapshot
            visualSnapshot = nil
            let extraMove = result.snapshot.movesRemaining == current.movesRemaining
            note = result.fulfilledDessertIdentifiers.isEmpty ? (extraMove ? "Sweet! 4+ matched: +1 move." : "Sweet mix!") : "Order complete! Next dessert is ready."
            SugarWorkshopHapticFeedback.playSuccess(enabled: container?.applicationState.hapticFeedbackEnabled ?? false)
            if result.snapshot.status == .playing {
                persist()
                holdInput(reduceMotion: reduceMotion, calm: calm, then: nil)
            } else {
                let saved = finish(result.snapshot)
                celebration = saved
                holdInput(reduceMotion: reduceMotion, calm: calm, terminal: true) { [weak self] in
                    guard saved else { return }
                    self?.celebration = false
                    self?.showResults = true
                }
            }
        }
    }

    func replay(_ container: SugarWorkshopRuntimeDependencyGraph, levelIdentifier: Int) {
        showResults = false
        snapshot = nil
        visualSnapshot = nil
        isResolving = false
        attach(container, levelIdentifier: levelIdentifier)
    }

    func persist() {
        guard let snapshot, snapshot.status == .playing, let matches = container?.matches else { return }
        do {
            try matches.save(snapshot)
            failure = ""
        } catch {
            failure = error.localizedDescription
        }
    }

    func coachTap(_ kind: SugarWorkshopKitchenIngredientIdentity) {
        guard let sequence = coachSequence, coachProgress < sequence.count else { return }
        if sequence[coachProgress] == kind {
            coachProgress += 1
            if coachProgress == sequence.count { completeCoach() }
        } else {
            coachProgress = 0
        }
    }

    var coachTopic: SugarWorkshopMechanicTopic? { topic }

    var coachSequence: [SugarWorkshopKitchenIngredientIdentity]? {
        snapshot?.orders.first(where: { !$0.isFulfilled })?.sequence
    }

    var chainSummary: String {
        guard let snapshot else { return "" }
        return chain.compactMap { index in
            snapshot.cells.indices.contains(index) ? snapshot.cells[index].payload?.kind.displayName : nil
        }.joined(separator: " then ")
    }

    func completeCoach() {
        if let topic { container?.preferences.setMechanicSeen(topic) }
        showCoach = false
    }

    private func holdInput(reduceMotion: Bool, calm: Bool, terminal: Bool = false, then completion: (() -> Void)?) {
        isResolving = true
        let delay: UInt64 = terminal ? 1_200_000_000 : ((reduceMotion || calm) ? 40_000_000 : 300_000_000)
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: delay)
            isResolving = false
            completion?()
        }
    }

    private func finish(_ snapshot: SugarWorkshopGameSnapshot) -> Bool {
        guard recordedTerminal == false else { return true }
        guard let container, let levels = container.levels, let orders = container.orders, let tallies = container.tallies, let achievements = container.achievements, let matches = container.matches, let recipes = container.recipes, let pantry = container.pantry, let shopping = container.shopping else { return false }
        do {
            let outcome = try container.recorder.record(snapshot: snapshot, levels: levels, orders: orders, tallies: tallies, achievements: achievements, matches: matches, preferences: container.preferences, recipes: recipes, pantry: pantry, shopping: shopping)
            recordedTerminal = true
            container.applicationState.latestOutcome = outcome
            container.applicationState.bump()
            failure = ""
            return true
        } catch {
            failure = error.localizedDescription
            return false
        }
    }
}

struct SugarWorkshopActiveMatchScreen: View {
    let levelIdentifier: Int
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation
    @Environment(\.sugarWorkshopTabBarOverlap) private var tabBarOverlap
    @StateObject private var presenter = SugarWorkshopActiveMatchPresenter()

    var body: some View {
        playfield
        .background { SugarWorkshopSceneBackground(assetCatalogName: sceneName) }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { presenter.attach(container, levelIdentifier: levelIdentifier) }
        .onChange(of: levelIdentifier) { identifier in presenter.attach(container, levelIdentifier: identifier) }
        .onChange(of: scenePhase) { phase in
            if phase != .active { presenter.persist() }
        }
        .overlay { coachOverlay }
        .overlay {
            if presenter.showResults {
                SugarWorkshopMatchResultsScreen(
                    levelIdentifier: levelIdentifier,
                    outcome: presenter.snapshot.map { SugarWorkshopGameEngine().outcome(from: $0) },
                    onReplay: { presenter.replay(container, levelIdentifier: levelIdentifier) },
                    onNext: { next in
                        presenter.showResults = false
                        applicationState.openLevel(next)
                    }
                )
                .transition(.opacity)
                .zIndex(2)
            }
        }
        .animation(reduceMotion || calmAnimation ? nil : .easeInOut(duration: 0.25), value: presenter.showResults)
        .overlay {
            if presenter.celebration {
                Text(presenter.snapshot?.status == .won ? "Order complete! ✨" : "Out of moves")
                    .font(SugarWorkshopTypography.titleSection())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .padding(SugarWorkshopSpacing.generous)
                    .sugarWorkshopRestAffordance(fill: SugarWorkshopColorPalette.vanilla)
                    .allowsHitTesting(false)
            }
        }
    }

    private var playfield: some View {
        GeometryReader { geo in
            let budget = max(geo.size.height - tabBarOverlap, 0)
            Group {
                if verticalSizeClass == .compact {
                    HStack(alignment: .top, spacing: SugarWorkshopSpacing.compact) {
                        ScrollView(showsIndicators: false) {
                            orderColumn
                        }
                        .frame(width: min(220, geo.size.width * 0.38))
                        boardAndControls
                    }
                } else {
                    VStack(spacing: SugarWorkshopSpacing.compact) {
                        orderColumn
                        boardAndControls
                    }
                }
            }
            .padding(.horizontal, SugarWorkshopSpacing.compact)
            .frame(width: geo.size.width, height: budget, alignment: .top)
        }
    }

    private var orderColumn: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            if let snapshot = presenter.snapshot {
                SugarWorkshopMatchStatusRow(snapshot: snapshot, onBack: { applicationState.popPlay() })
                if let order = snapshot.orders.first(where: { !$0.isFulfilled }) ?? snapshot.orders.last {
                    SugarWorkshopOrderBanner(order: order, selectedCount: presenter.selectedCount(for: order), completedOrders: snapshot.orders.filter(\.isFulfilled).count, totalOrders: snapshot.orders.count)
                }
            }
            HStack(spacing: SugarWorkshopSpacing.compact) {
                Text(presenter.guidance)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                Button("Hint \(presenter.hintsRemaining)") { presenter.showHint() }
                    .font(SugarWorkshopTypography.labelCompact())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .padding(.horizontal, SugarWorkshopSpacing.regular)
                    .frame(height: 40)
                    .background(Capsule().fill(SugarWorkshopColorPalette.vanilla))
                    .opacity(presenter.hintsRemaining > 0 ? 1 : 0.5)
                    .disabled(presenter.hintsRemaining == 0 || presenter.isResolving)
                    .accessibilityLabel("Hint, \(presenter.hintsRemaining) remaining this attempt")
                Button("Clear") { presenter.clearChain() }
                    .font(SugarWorkshopTypography.labelCompact())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .padding(.horizontal, SugarWorkshopSpacing.compact)
                    .frame(height: 40)
                    .background(Capsule().fill(SugarWorkshopColorPalette.iceBlue))
            }
            .frame(height: 44)
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
        }
    }

    private var boardAndControls: some View {
        VStack(spacing: SugarWorkshopSpacing.compact) {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay { boardSlot }
            HStack(spacing: SugarWorkshopSpacing.compact) {
                mixButton(title: "↺  MIX LEFT", direction: .counterclockwise)
                mixButton(title: "MIX RIGHT  ↻", direction: .clockwise)
            }
            .frame(height: verticalSizeClass == .compact ? 50 : 58)
            .padding(.bottom, SugarWorkshopSpacing.tiny)
        }
    }

    private func mixButton(title: String, direction: SugarWorkshopRotationDirection) -> some View {
        let enabled = !presenter.chain.isEmpty && !presenter.isResolving
        return Button(action: { presenter.mix(direction, reduceMotion: reduceMotion, calm: calmAnimation) }) {
            GeometryReader { geo in
                ZStack {
                    if let image = SugarWorkshopAssetProvider.bundledImage(named: "Primary Button") {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: geo.size.width, height: geo.size.height)
                    } else {
                        Capsule().fill(SugarWorkshopColorPalette.raspberry)
                    }
                    Text(title)
                        .font(SugarWorkshopTypography.labelCompact())
                        .foregroundStyle(SugarWorkshopColorPalette.frosting)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 12)
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .shadow(color: presenter.hintDirection == direction ? SugarWorkshopColorPalette.goldenCaramel : .clear, radius: 8)
                .opacity(enabled ? 1 : 0.45)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
        .disabled(!enabled)
    }

    private var boardSlot: some View {
        GeometryReader { slot in
            let side = max(0, min(slot.size.width, slot.size.height))
            framedBoard(side: side)
                .frame(width: slot.size.width, height: slot.size.height)
        }
    }

    @ViewBuilder
    private func framedBoard(side: CGFloat) -> some View {
        if let snapshot = presenter.snapshot, side > 1 {
            SugarWorkshopSpriteBoard(
                snapshot: presenter.visualSnapshot ?? snapshot,
                chain: presenter.chain,
                hint: presenter.hintIndex,
                enabled: !presenter.isResolving && !presenter.showCoach,
                calm: reduceMotion || calmAnimation,
                onTouch: { index, starting in presenter.touch(index, starting: starting) },
                onRelease: { presenter.release(reduceMotion: reduceMotion, calm: calmAnimation) },
                onCancel: presenter.abandonStroke
            )
            .padding(SugarWorkshopSpacing.compact)
            .frame(width: side, height: side)
            .background {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(SugarWorkshopColorPalette.cocoa.opacity(0.72))
                    .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(SugarWorkshopColorPalette.goldenCaramel.opacity(0.95), lineWidth: 3))
                    .sugarWorkshopSoftLift()
            }
        }
    }

    @ViewBuilder
    private var coachOverlay: some View {
        if presenter.showCoach, let topic = presenter.coachTopic, let sequence = presenter.coachSequence {
            SugarWorkshopMechanicCoach(topic: topic, sequence: sequence, progress: presenter.coachProgress, onTap: presenter.coachTap, onContinue: presenter.completeCoach)
        }
    }

    private var sceneName: String {
        let chapter = SugarWorkshopLevelCatalog.configuration(for: levelIdentifier)?.chapterIndex ?? 1
        return SugarWorkshopChapterLibrary.artworkName(for: chapter)
    }

    private var headerTitle: String {
        SugarWorkshopLevelCatalog.configuration(for: levelIdentifier)?.chapterTitle ?? "Play"
    }

    private var headerSubtitle: String { "Level \(levelIdentifier)" }
}

struct SugarWorkshopMatchStatusRow: View {
    let snapshot: SugarWorkshopGameSnapshot
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: SugarWorkshopSpacing.compact) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(SugarWorkshopColorPalette.vanilla))
                    .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 2))
            }
            .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
            .accessibilityLabel("Back to levels")
            Text("LEVEL \(snapshot.levelIdentifier)")
                .font(SugarWorkshopTypography.labelCompact())
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                .padding(.horizontal, SugarWorkshopSpacing.regular)
                .frame(height: 40)
                .background(Capsule().fill(SugarWorkshopColorPalette.vanilla.opacity(0.95)))
            Spacer(minLength: 4)
            HStack(spacing: 5) {
                Image(systemName: "arrow.triangle.2.circlepath")
                Text("\(snapshot.movesRemaining)")
            }
            .font(SugarWorkshopTypography.labelCompact())
            .foregroundStyle(SugarWorkshopColorPalette.frosting)
            .padding(.horizontal, SugarWorkshopSpacing.regular)
            .frame(height: 44)
            .background(Capsule().fill(SugarWorkshopColorPalette.raspberry))
            .overlay(Capsule().stroke(Color.white.opacity(0.75), lineWidth: 2))
            .accessibilityLabel("\(snapshot.movesRemaining) moves remaining")
        }
        .padding(.horizontal, SugarWorkshopSpacing.tiny)
        .padding(.vertical, SugarWorkshopSpacing.tiny)
    }
}

struct SugarWorkshopOrderBanner: View {
    let order: SugarWorkshopActiveDessertOrderProgress
    let selectedCount: Int
    let completedOrders: Int
    let totalOrders: Int
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ORDER \(min(completedOrders + 1, totalOrders)) OF \(totalOrders)")
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.66))
                    Text(order.title)
                        .font(SugarWorkshopTypography.titleCard())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 4)
                Text(order.isFulfilled ? "DONE ✓" : "\(order.progressIndex)/\(order.sequence.count)")
                    .font(SugarWorkshopTypography.labelCompact())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .padding(.horizontal, SugarWorkshopSpacing.compact)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(SugarWorkshopColorPalette.vanilla))
            }
            if let target = order.remaining.first ?? order.sequence.first {
                HStack(spacing: SugarWorkshopSpacing.regular) {
                    SugarWorkshopAssetProvider.ingredientSlot(target, width: 42, height: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Collect \(target.displayName)")
                            .font(SugarWorkshopTypography.labelCompact())
                        Text(order.remaining.count < 3 && !order.isFulfilled ? "Match 3 or a square to finish" : "Match 3 or a 2×2 square")
                            .font(SugarWorkshopTypography.captionQuiet())
                    }
                    Spacer()
                }
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
            }
        }
        .padding(SugarWorkshopSpacing.regular)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [SugarWorkshopColorPalette.berryPink, SugarWorkshopColorPalette.vanilla], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.85), lineWidth: 2))
                .sugarWorkshopSoftLift()
        }
    }

 }
