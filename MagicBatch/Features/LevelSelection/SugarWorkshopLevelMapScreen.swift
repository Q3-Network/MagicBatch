import SwiftUI
import Combine

final class SugarWorkshopLevelMapPresenter: ObservableObject {
    @Published var levels: [SugarWorkshopStoredLevelProgressEntry] = []
    @Published var chapter = 1
    @Published var notice = ""

    func reload(_ container: SugarWorkshopRuntimeDependencyGraph) {
        levels = (try? container.levels?.all()) ?? []
        let next = SugarWorkshopProgressEngine.nextPlayableIdentifier(levels: levels)
        chapter = container.applicationState.selectedWorld ?? (next - 1) / 10 + 1
        container.applicationState.selectedWorld = chapter
    }

    func stars(for identifier: Int) -> Int {
        levels.first { $0.levelIdentifier == identifier }?.bestStars ?? 0
    }

    func open(_ configuration: SugarWorkshopLevelConfiguration, state: SugarWorkshopLiveNavigationSession) {
        guard SugarWorkshopProgressEngine.isLevelUnlocked(identifier: configuration.identifier, levels: levels) else { return }
        notice = ""
        state.openLevel(configuration.identifier)
    }
}

struct SugarWorkshopLevelMapScreen: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var presenter = SugarWorkshopLevelMapPresenter()

    var body: some View {
        ScrollView(showsIndicators: false) {
            SugarWorkshopLevelMapBody(presenter: presenter)
        }
        .ignoresSafeArea(.container, edges: .bottom)
        .background { SugarWorkshopSceneBackground(assetCatalogName: SugarWorkshopChapterLibrary.artworkName(for: presenter.chapter), softensDetail: false) }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { presenter.reload(container) }
        .onChange(of: applicationState.revision) { _ in presenter.reload(container) }
        .onChange(of: applicationState.selectedWorld) { world in
            if let world { presenter.chapter = world }
        }
    }
}

struct SugarWorkshopLevelMapBody: View {
    @ObservedObject var presenter: SugarWorkshopLevelMapPresenter
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    private let rowHeight: CGFloat = 124

    var body: some View {
        VStack(spacing: SugarWorkshopSpacing.regular) {
            HStack {
                Button(action: { applicationState.section = .workshop }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .frame(width: 46, height: 46)
                        .background(Circle().fill(SugarWorkshopColorPalette.vanilla))
                        .overlay(Circle().stroke(Color.white.opacity(0.95), lineWidth: 3))
                        .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.28), radius: 5, y: 3)
                }
                .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
                .accessibilityLabel("Back to home")
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(SugarWorkshopColorPalette.raspberry)
                    Text("\(presenter.levels.reduce(0) { $0 + $1.bestStars })")
                        .font(SugarWorkshopTypography.labelCompact())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                }
                .padding(SugarWorkshopSpacing.compact)
                .background(Capsule().fill(SugarWorkshopColorPalette.vanilla))
                .accessibilityLabel("\(presenter.levels.reduce(0) { $0 + $1.bestStars }) stars earned")
            }
            .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            chapterSelector
            if !presenter.notice.isEmpty {
                SugarWorkshopFailureBanner(message: presenter.notice)
                    .padding(.horizontal, SugarWorkshopSpacing.comfortable)
            }
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    SugarWorkshopLevelTrail(count: chapterLevels.count, rowHeight: rowHeight)
                        .stroke(SugarWorkshopColorPalette.frosting.opacity(0.9), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round, dash: [2, 13]))
                    ForEach(Array(chapterLevels.enumerated()), id: \.element.id) { index, level in
                        let unlocked = SugarWorkshopProgressEngine.isLevelUnlocked(identifier: level.identifier, levels: presenter.levels)
                        let next = level.identifier == SugarWorkshopProgressEngine.nextPlayableIdentifier(levels: presenter.levels)
                        SugarWorkshopLevelMapNode(level: level, stars: presenter.stars(for: level.identifier), unlocked: unlocked, next: next) {
                            presenter.open(level, state: applicationState)
                        }
                        .position(x: geometry.size.width * (index.isMultiple(of: 2) ? 0.31 : 0.69), y: CGFloat(index) * rowHeight + rowHeight / 2)
                    }
                }
            }
            .frame(height: CGFloat(chapterLevels.count) * rowHeight)
        }
        .padding(.top, SugarWorkshopSpacing.regular)
        .padding(.bottom, SugarWorkshopSpacing.regular)
    }

    private var chapterSelector: some View {
        HStack(spacing: SugarWorkshopSpacing.compact) {
            chapterButton(symbol: "‹", enabled: presenter.chapter > 1) { selectWorld(presenter.chapter - 1) }
            VStack(spacing: 2) {
                Text("WORLD \(presenter.chapter) / 6")
                    .font(SugarWorkshopTypography.captionQuiet())
                Text(SugarWorkshopChapterLibrary.title(for: presenter.chapter))
                    .font(SugarWorkshopTypography.titleCard())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(SugarWorkshopColorPalette.cocoa)
            .frame(maxWidth: .infinity)
            chapterButton(symbol: "›", enabled: presenter.chapter < 6) { selectWorld(presenter.chapter + 1) }
        }
        .padding(SugarWorkshopSpacing.regular)
        .background(Capsule().fill(SugarWorkshopColorPalette.vanilla.opacity(0.94)))
        .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 2))
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
    }

    private func selectWorld(_ world: Int) {
        presenter.chapter = world
        applicationState.selectedWorld = world
    }

    private func chapterButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol).font(.system(size: 30, weight: .bold))
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                .frame(width: 44, height: 44)
                .background(Circle().fill(SugarWorkshopColorPalette.berryPink))
                .opacity(enabled ? 1 : 0.35)
        }
        .disabled(!enabled)
        .accessibilityLabel(symbol == "‹" ? "Previous world" : "Next world")
    }

    private var chapterLevels: [SugarWorkshopLevelConfiguration] {
        SugarWorkshopLevelCatalog.configurations.filter { $0.chapterIndex == presenter.chapter }
    }
}

struct SugarWorkshopLevelTrail: Shape {
    let count: Int
    let rowHeight: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard count > 0 else { return path }
        path.move(to: CGPoint(x: rect.width * 0.31, y: rowHeight / 2))
        for index in 1..<count {
            let y = CGFloat(index) * rowHeight + rowHeight / 2
            let x = rect.width * (index.isMultiple(of: 2) ? 0.31 : 0.69)
            let previousX = rect.width * (index.isMultiple(of: 2) ? 0.69 : 0.31)
            path.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: previousX, y: y - rowHeight / 2), control2: CGPoint(x: x, y: y - rowHeight / 2))
        }
        return path
    }
}

struct SugarWorkshopLevelMapNode: View {
    let level: SugarWorkshopLevelConfiguration
    let stars: Int
    let unlocked: Bool
    let next: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ZStack {
                    Circle().fill(unlocked ? SugarWorkshopColorPalette.goldenCaramel : SugarWorkshopColorPalette.softBlue)
                        .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: next ? 5 : 3))
                        .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.25), radius: 5, y: 4)
                    if unlocked {
                        Text("\(level.identifier)").font(SugarWorkshopTypography.numeralStat()).foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    } else {
                        Image(systemName: "lock.fill").font(.system(size: 22)).foregroundStyle(SugarWorkshopColorPalette.cocoa.opacity(0.65))
                    }
                }
                .frame(width: next ? 76 : 66, height: next ? 76 : 66)
                if unlocked {
                    SugarWorkshopStarReadout(stars: stars)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(SugarWorkshopColorPalette.cocoa.opacity(0.88)))
                }
                else { Text("Level \(level.identifier)").font(SugarWorkshopTypography.captionQuiet()).foregroundStyle(SugarWorkshopSemanticColor.primaryText) }
            }
            .frame(width: 110, height: 110)
            .contentShape(Rectangle())
        }
        .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
        .disabled(!unlocked)
        .accessibilityLabel("Level \(level.identifier), \(unlocked ? "\(stars) stars" : "locked")")
    }
}

struct SugarWorkshopLevelCard: View {
    let configuration: SugarWorkshopLevelConfiguration
    let stars: Int
    let unlocked: Bool
    let emphasized: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SugarWorkshopLevelCardFace(configuration: configuration, stars: stars, unlocked: unlocked)
                .sugarWorkshopRestAffordance(fill: unlocked ? SugarWorkshopSemanticColor.cardSurface : SugarWorkshopSemanticColor.lockedSurface)
                .modifier(SugarWorkshopOptionalLift(enabled: emphasized))
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
        .padding(.leading, configuration.indexInChapter.isMultiple(of: 2) ? 36 : SugarWorkshopSpacing.comfortable)
        .padding(.trailing, configuration.indexInChapter.isMultiple(of: 2) ? SugarWorkshopSpacing.comfortable : 36)
        .accessibilityLabel("Level \(configuration.identifier)")
    }
}

struct SugarWorkshopOptionalLift: ViewModifier {
    let enabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content.sugarWorkshopSoftLift()
        } else {
            content
        }
    }
}

struct SugarWorkshopLevelCardFace: View {
    let configuration: SugarWorkshopLevelConfiguration
    let stars: Int
    let unlocked: Bool

    var body: some View {
        HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
            Text("\(configuration.identifier)")
                .font(SugarWorkshopTypography.numeralStat())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .frame(width: 54)
            VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                Text(configuration.orders.first?.dessertName ?? configuration.chapterTitle)
                    .font(SugarWorkshopTypography.titleCard())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(configuration.boardLabel) · \(configuration.moveLimit) moves")
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                SugarWorkshopStarReadout(stars: unlocked ? stars : 0)
            }
            Spacer(minLength: SugarWorkshopSpacing.compact)
            SugarWorkshopLevelIngredientCluster(kinds: Array(configuration.ingredientPool.prefix(3)), enabled: unlocked)
        }
        .padding(SugarWorkshopSpacing.comfortable)
        .frame(maxWidth: .infinity, minHeight: SugarWorkshopSpacing.levelCardHeight, alignment: .leading)
    }
}

struct SugarWorkshopLevelIngredientCluster: View {
    let kinds: [SugarWorkshopKitchenIngredientIdentity]
    let enabled: Bool

    var body: some View {
        HStack(spacing: 2) {
            ForEach(kinds) { kind in
                SugarWorkshopAssetProvider.ingredientSlot(kind, width: 28, height: 28, isEnabled: enabled)
            }
        }
    }
}

struct SugarWorkshopStarReadout: View {
    let stars: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...3, id: \.self) { index in
                Image(systemName: index <= stars ? "star.fill" : "star")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(index <= stars ? SugarWorkshopColorPalette.goldenCaramel : SugarWorkshopColorPalette.frosting)
            }
        }
        .accessibilityLabel("\(stars) stars")
    }
}
