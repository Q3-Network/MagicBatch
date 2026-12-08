import SwiftUI
import Combine

struct SugarWorkshopMatchResultsScreen: View {
    let levelIdentifier: Int
    var outcome: SugarWorkshopMatchOutcome? = nil
    var onReplay: (() -> Void)? = nil
    var onNext: ((Int) -> Void)? = nil
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var record: SugarWorkshopStoredLevelProgressEntry?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.opacity(0.58).ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: SugarWorkshopSpacing.regular) {
                        Text("\(outcomeTitle) · Level \(levelIdentifier)")
                            .font(SugarWorkshopTypography.titleSection())
                            .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        resultBody
                    }
                    .padding(SugarWorkshopSpacing.comfortable)
                    .frame(maxWidth: 500, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: 32, style: .continuous)
                            .fill(SugarWorkshopColorPalette.cream)
                            .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).stroke(Color.white.opacity(0.9), lineWidth: 3))
                            .sugarWorkshopSoftLift()
                    }
                    .padding(SugarWorkshopSpacing.comfortable)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
            }
        }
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
                Text("Earn your best stars on each level and spend them on permanent upgrades.")
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            }
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sugarWorkshopRestAffordance()
    }

    private var sceneName: String {
        let chapter = SugarWorkshopLevelCatalog.configuration(for: levelIdentifier)?.chapterIndex ?? 1
        return SugarWorkshopChapterLibrary.artworkName(for: chapter)
    }

    private var actions: some View {
        VStack(spacing: SugarWorkshopSpacing.regular) {
            if let next = nextIdentifier, matchingOutcome?.won == true {
                SugarWorkshopPrimaryButton(title: "Next level") {
                    if let onNext { onNext(next) } else { applicationState.openLevel(next) }
                }
            } else {
                SugarWorkshopPrimaryButton(title: "Play again") { replay() }
            }
            if matchingOutcome?.won == true {
                SugarWorkshopSecondaryButton(title: "Upgrades") { applicationState.section = .progress; applicationState.progressPath = [] }
                SugarWorkshopSecondaryButton(title: "Replay level") { replay() }
            }
            SugarWorkshopSecondaryButton(title: "Level map") { applicationState.closePlayToMap() }
            SugarWorkshopSecondaryButton(title: "Home") { applicationState.section = .workshop; applicationState.playPath = [] }
        }
    }

    private var matchingOutcome: SugarWorkshopMatchOutcome? {
        let result = outcome ?? applicationState.latestOutcome
        guard let result, result.levelIdentifier == levelIdentifier else { return nil }
        return result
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
        guard matchingOutcome?.won == true else { return nil }
        return next
    }

    private func replay() {
        do {
            try container.matches?.clear()
            applicationState.latestOutcome = nil
            if let onReplay {
                onReplay()
            } else {
                applicationState.playPath = [.levelBoard(levelIdentifier)]
            }
        } catch {
            applicationState.failureMessage = error.localizedDescription
        }
    }
}
