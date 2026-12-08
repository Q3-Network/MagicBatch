import SwiftUI
import Combine

struct SugarWorkshopMatchResultsScreen: View {
    let levelIdentifier: Int
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var record: SugarWorkshopStoredLevelProgressEntry?

    var body: some View {
        VStack(spacing: 0) {
            SugarWorkshopFixedHeader(title: outcomeTitle, subtitle: "Level \(levelIdentifier)", onBack: { applicationState.closePlayToMap() })
            SugarWorkshopFadedScroll {
                resultBody
                    .padding(SugarWorkshopSpacing.comfortable)
            }
        }
        .sugarWorkshopScreenBackground()
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { record = (try? container.levels?.all())?.first { $0.levelIdentifier == levelIdentifier } }
    }

    private var resultBody: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.generous) {
            if verticalSizeClass == .compact {
                HStack(alignment: .top) { summary; actions }
            } else {
                summary
                actions
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopStarReadout(stars: shownStars)
            Text("Score \(shownScore)").font(SugarWorkshopTypography.numeralStat()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Text("Best saved score \(record?.bestScore ?? shownScore)").font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            Text("Moves used \(shownMoves)").font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            if let outcome = matchingOutcome, outcome.won {
                Text("Dessert formulas from this level are now in your collection. They are not cooking recipes.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            }
        }
    }

    private var actions: some View {
        VStack(spacing: SugarWorkshopSpacing.regular) {
            SugarWorkshopPrimaryButton(title: "Replay level") { replay() }
            if let next = nextIdentifier {
                SugarWorkshopSecondaryButton(title: "Next level") { applicationState.openLevel(next) }
            }
            SugarWorkshopSecondaryButton(title: "Level map") { applicationState.closePlayToMap() }
        }
    }

    private var matchingOutcome: SugarWorkshopMatchOutcome? {
        guard let outcome = applicationState.latestOutcome, outcome.levelIdentifier == levelIdentifier else { return nil }
        return outcome
    }

    private var shownStars: Int { matchingOutcome?.stars ?? record?.bestStars ?? 0 }
    private var shownScore: Int { matchingOutcome?.score ?? record?.bestScore ?? 0 }
    private var shownMoves: Int { matchingOutcome?.movesUsed ?? 0 }
    private var outcomeTitle: String {
        if let matchingOutcome { return matchingOutcome.won ? "Orders complete" : "Out of moves" }
        return "Level results"
    }

    private var nextIdentifier: Int? {
        let next = levelIdentifier + 1
        guard next <= 60 else { return nil }
        let levels = (try? container.levels?.all()) ?? []
        return SugarWorkshopProgressEngine.isLevelUnlocked(identifier: next, levels: levels) ? next : nil
    }

    private func replay() {
        do {
            try container.matches?.clear()
            applicationState.latestOutcome = nil
            applicationState.playPath = [.levelBoard(levelIdentifier)]
        } catch {
            applicationState.failureMessage = error.localizedDescription
        }
    }
}
