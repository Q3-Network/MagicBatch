import SwiftUI
import Combine

final class SugarWorkshopActiveMatchPresenter: ObservableObject {
    @Published var snapshot: SugarWorkshopGameSnapshot?
    @Published var chain: [Int] = []
    @Published var isResolving = false
    @Published var note = ""
    @Published var showCoach = false
    @Published var failure = ""
    @Published var coachProgress = 0
    private var topic: SugarWorkshopMechanicTopic?
    private let engine = SugarWorkshopGameEngine()
    private var container: SugarWorkshopRuntimeDependencyGraph?
    private var attachedLevel: Int?
    private var recordedTerminal = false

    func attach(_ container: SugarWorkshopRuntimeDependencyGraph, levelIdentifier: Int) {
        guard attachedLevel != levelIdentifier || snapshot == nil else { return }
        self.container = container
        attachedLevel = levelIdentifier
        guard let configuration = SugarWorkshopLevelCatalog.configuration(for: levelIdentifier) else { return }
        if let saved = try? container.matches?.load(), saved.levelIdentifier == levelIdentifier, saved.status == .playing {
            snapshot = saved
        } else {
            snapshot = engine.openingSnapshot(for: configuration)
            persist()
        }
        if let topic = configuration.coachTopic, container.preferences.mechanicSeen(topic) == false {
            self.topic = topic
            showCoach = true
            coachProgress = 0
        }
    }

    func touch(_ index: Int?) {
        guard isResolving == false, showCoach == false, let snapshot else { return }
        let enabled = container?.applicationState.hapticFeedbackEnabled ?? false
        switch engine.interpretTouch(index: index, chain: chain, snapshot: snapshot) {
        case .unchanged:
            break
        case .updated(let next):
            if next.count > chain.count { SugarWorkshopHapticFeedback.playSelection(enabled: enabled) }
            chain = next
        case .rejected:
            SugarWorkshopHapticFeedback.playWarning(enabled: enabled)
        }
    }

    func release(reduceMotion: Bool, calm: Bool) {
        guard isResolving == false, let current = snapshot else { return }
        guard let result = engine.commit(chain: chain, snapshot: current) else {
            chain = []
            return
        }
        chain = []
        snapshot = result.snapshot
        note = result.didRearrange ? "The board was rearranged to keep a path open." : ""
        SugarWorkshopHapticFeedback.playSuccess(enabled: container?.applicationState.hapticFeedbackEnabled ?? false)
        if result.snapshot.status == .playing {
            persist()
            holdInput(reduceMotion: reduceMotion, calm: calm, then: nil)
        } else {
            let saved = finish(result.snapshot)
            let levelIdentifier = result.snapshot.levelIdentifier
            holdInput(reduceMotion: reduceMotion, calm: calm) { [weak self] in
                guard saved else { return }
                self?.container?.applicationState.playPath.append(.matchResults(levelIdentifier))
            }
        }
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
        snapshot?.orders.first?.sequence
    }

    private func completeCoach() {
        if let topic { container?.preferences.setMechanicSeen(topic) }
        showCoach = false
    }

    private func holdInput(reduceMotion: Bool, calm: Bool, then completion: (() -> Void)?) {
        isResolving = true
        let delay: UInt64 = (reduceMotion || calm) ? 40_000_000 : 380_000_000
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
    @StateObject private var presenter = SugarWorkshopActiveMatchPresenter()

    var body: some View {
        VStack(spacing: 0) {
            SugarWorkshopFixedHeader(title: headerTitle, subtitle: headerSubtitle, onBack: { applicationState.popPlay() })
            playfield
        }
        .sugarWorkshopScreenBackground()
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { presenter.attach(container, levelIdentifier: levelIdentifier) }
        .onChange(of: scenePhase) { phase in
            if phase != .active { presenter.persist() }
        }
        .overlay { coachOverlay }
    }

    private var playfield: some View {
        Group {
            if verticalSizeClass == .compact {
                HStack(alignment: .top, spacing: SugarWorkshopSpacing.compact) {
                    orderColumn
                    board
                }
            } else {
                VStack(spacing: SugarWorkshopSpacing.compact) {
                    orderColumn
                    board
                }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.compact)
    }

    private var orderColumn: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            if let snapshot = presenter.snapshot {
                SugarWorkshopMatchStatusRow(snapshot: snapshot)
                ForEach(snapshot.orders) { order in
                    SugarWorkshopOrderBanner(order: order)
                }
            }
            if presenter.note.isEmpty == false {
                Text(presenter.note).font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            }
            if presenter.failure.isEmpty == false { SugarWorkshopFailureBanner(message: presenter.failure) }
        }
    }

    @ViewBuilder
    private var board: some View {
        if let snapshot = presenter.snapshot {
            SugarWorkshopFallingBoard(snapshot: snapshot, chain: presenter.chain, isResolving: presenter.isResolving, onTouch: presenter.touch, onRelease: {
                presenter.release(reduceMotion: reduceMotion, calm: calmAnimation)
            })
            .padding(EdgeInsets(top: 52, leading: 34, bottom: 44, trailing: 34))
            .background(
                SugarWorkshopCatalogPlate(
                    assetCatalogName: "Game Board Frame",
                    fallback: Color.clear,
                    topFraction: 0.2,
                    bottomFraction: 0.16,
                    sideFraction: 0.14
                )
            )
            .aspectRatio(1, contentMode: .fit)
        }
    }

    @ViewBuilder
    private var coachOverlay: some View {
        if presenter.showCoach, let topic = presenter.coachTopic, let sequence = presenter.coachSequence {
            SugarWorkshopMechanicCoach(topic: topic, sequence: sequence, progress: presenter.coachProgress, onTap: presenter.coachTap)
        }
    }

    private var headerTitle: String {
        SugarWorkshopLevelCatalog.configuration(for: levelIdentifier)?.chapterTitle ?? "Play"
    }

    private var headerSubtitle: String { "Level \(levelIdentifier)" }
}

struct SugarWorkshopMatchStatusRow: View {
    let snapshot: SugarWorkshopGameSnapshot

    var body: some View {
        HStack {
            Text("Moves \(snapshot.movesRemaining)")
                .font(SugarWorkshopTypography.labelCompact())
            Spacer()
            Text("Score \(snapshot.score)")
                .font(SugarWorkshopTypography.labelCompact())
        }
        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
    }
}

struct SugarWorkshopOrderBanner: View {
    let order: SugarWorkshopActiveDessertOrderProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(order.title)
                .font(SugarWorkshopTypography.labelCompact())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Text(sequenceText)
                .font(SugarWorkshopTypography.captionQuiet())
                .foregroundStyle(order.isFulfilled ? SugarWorkshopSemanticColor.quietText : SugarWorkshopSemanticColor.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(SugarWorkshopSpacing.compact)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.chip, style: .continuous).fill(order.isFulfilled ? SugarWorkshopSemanticColor.successSurface : SugarWorkshopSemanticColor.raisedSurface))
    }

    private var sequenceText: String {
        order.sequence.enumerated().map { index, kind in
            index < order.progressIndex ? "\(kind.displayName) done" : kind.displayName
        }.joined(separator: " then ")
    }
}
