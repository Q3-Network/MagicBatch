import SwiftUI
import Combine

@main
struct SugarWorkshopApplicationEntryPoint: App {
    @StateObject private var container = SugarWorkshopRuntimeDependencyGraph()

    var body: some Scene {
        WindowGroup {
            SugarWorkshopLaunchFlowHost()
                .environmentObject(container)
                .environmentObject(container.applicationState)
                .environmentObject(container.keyboardRelay)
                .environment(\.sugarWorkshopCalmAnimation, container.applicationState.calmAnimationEnabled)
                .background(SugarWorkshopSemanticColor.screenBackground.ignoresSafeArea())
        }
    }
}

struct SugarWorkshopLaunchFlowHost: View {
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @StateObject private var launch = SugarWorkshopLaunchPresenter()

    var body: some View {
        launched
            .onAppear { launch.start(container: container) }
            .environment(\.sugarWorkshopCalmAnimation, applicationState.calmAnimationEnabled)
            .animation(SugarWorkshopInterfaceMotionScale.sheetAppearance, value: applicationState.activeSheet)
    }

    @ViewBuilder
    private var launched: some View {
        switch launch.phase {
        case .splash:
            SugarWorkshopSplashScreen(presenter: launch)
        case .onboarding:
            SugarWorkshopOnboardingScreen(onFinished: launch.finishOnboarding)
        case .ready:
            SugarWorkshopPrimarySectionShell()
        }
    }
}

struct SugarWorkshopPrimarySectionShell: View {
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession

    var body: some View {
        SugarWorkshopSectionHost(section: applicationState.section)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .environment(\.sugarWorkshopTabBarOverlap, 0)
            .ignoresSafeArea(.keyboard, edges: .bottom)
        .sugarWorkshopDismissKeyboardOnOutsideTap()
        .sheet(item: $applicationState.activeSheet) { sheet in
            SugarWorkshopSheetHost(sheet: sheet)
                .sugarWorkshopDismissKeyboardOnOutsideTap()
        }
    }
}

struct SugarWorkshopSectionHost: View {
    let section: SugarWorkshopPrimarySection

    var body: some View {
        switch section {
        case .workshop: SugarWorkshopNavigationHost(section: .workshop) { SugarWorkshopDashboardScreen() }
        case .play: SugarWorkshopNavigationHost(section: .play) { SugarWorkshopLevelMapScreen() }
        case .recipes: SugarWorkshopNavigationHost(section: .recipes) { SugarWorkshopRecipeListScreen() }
        case .pantry: SugarWorkshopNavigationHost(section: .pantry) { SugarWorkshopPantryScreen() }
        case .progress: SugarWorkshopNavigationHost(section: .progress) { SugarWorkshopUpgradeScreen() }
        case .collection: SugarWorkshopNavigationHost(section: .collection) { SugarWorkshopDessertAlbumScreen() }
        }
    }
}

struct SugarWorkshopNavigationHost<Root: View>: View {
    let section: SugarWorkshopPrimarySection
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    private let root: Root

    init(section: SugarWorkshopPrimarySection, @ViewBuilder root: () -> Root) {
        self.section = section
        self.root = root()
    }

    var body: some View {
        NavigationStack(path: path) {
            root.navigationDestination(for: SugarWorkshopDestination.self) { destination in
                SugarWorkshopDestinationRouter(destination: destination)
            }
        }
    }

    private var path: Binding<[SugarWorkshopDestination]> {
        switch section {
        case .workshop:
            return $applicationState.workshopPath
        case .play:
            return $applicationState.playPath
        case .recipes:
            return $applicationState.recipePath
        case .pantry:
            return $applicationState.pantryPath
        case .progress:
            return $applicationState.progressPath
        case .collection:
            return $applicationState.collectionPath
        }
    }
}

struct SugarWorkshopDestinationRouter: View {
    let destination: SugarWorkshopDestination

    var body: some View { routed }

    @ViewBuilder
    private var routed: some View {
        switch destination {
        case .levelBoard(let identifier):
            SugarWorkshopActiveMatchScreen(levelIdentifier: identifier)
        case .matchResults(let identifier):
            SugarWorkshopMatchResultsScreen(levelIdentifier: identifier)
        case .dessertAlbum:
            SugarWorkshopDessertAlbumScreen()
        case .dessertDetail(let identifier):
            SugarWorkshopCollectedDessertReadingScreen(dessertIdentifier: identifier)
        case .recipeDetail(let identifier):
            SugarWorkshopSavedRecipeReadingScreen(recipeIdentifier: identifier)
        case .portionScaler(let identifier):
            SugarWorkshopPortionScreen(initialRecipeIdentifier: identifier)
        case .pantryDetail(let identifier):
            SugarWorkshopStoredPantryIngredientScreen(itemIdentifier: identifier)
        case .shoppingBoard:
            SugarWorkshopShoppingScreen()
        case .achievementWall:
            SugarWorkshopAchievementScreen()
        }
    }
}

struct SugarWorkshopSheetHost: View {
    let sheet: SugarWorkshopPresentedEditorSheet
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @State private var showPrivacy = false

    var body: some View { sheetBody }

    @ViewBuilder
    private var sheetBody: some View {
        switch sheet {
        case .recipeEditor(let identifier):
            SugarWorkshopRecipeEditorScreen(recipeIdentifier: identifier)
        case .pantryEditor(let identifier):
            SugarWorkshopPantryEditorScreen(itemIdentifier: identifier)
        case .shoppingBuilder:
            SugarWorkshopShoppingBuilderScreen()
        case .manualShoppingItem:
            SugarWorkshopManualShoppingScreen()
        case .settings:
            SugarWorkshopSettingsScreen(onPrivacy: { showPrivacy = true })
                .sheet(isPresented: $showPrivacy) {
                    SugarWorkshopPrivacyScreen(onBack: { showPrivacy = false })
                }
        }
    }
}

struct SugarWorkshopPrimarySectionTabBar: View {
    @Binding var selection: SugarWorkshopPrimarySection

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                plaque(in: proxy.size)
                HStack(spacing: 0) {
                    ForEach(SugarWorkshopPrimarySection.allCases) { section in
                        SugarWorkshopPrimarySectionTabButton(
                            section: section,
                            isSelected: selection == section,
                            medallion: proxy.size.height * 0.36
                        ) {
                            guard selection != section else { return }
                            selection = section
                        }
                    }
                }
                .padding(.horizontal, proxy.size.width * 0.09)
                .padding(.top, proxy.size.height * 0.27)
                .padding(.bottom, proxy.size.height * 0.18)
            }
        }
        .sugarWorkshopSoftLift()
        .accessibilityElement(children: .contain)
    }

    private func plaque(in size: CGSize) -> some View {
        Group {
            if let image = SugarWorkshopAssetProvider.bundledImage(named: "Tab Bar Background") {
                Image(uiImage: image)
                    .resizable()
                    .frame(width: size.width, height: size.height)
            } else {
                SugarWorkshopSemanticColor.tabBarSurface
            }
        }
        .allowsHitTesting(false)
    }
}

struct SugarWorkshopPrimarySectionTabButton: View {
    let section: SugarWorkshopPrimarySection
    let isSelected: Bool
    let medallion: CGFloat
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(SugarWorkshopSemanticColor.accent)
                            .overlay(Circle().stroke(SugarWorkshopSemanticColor.buttonLabel, lineWidth: 1.5))
                    }
                    SugarWorkshopAssetSlot(
                        assetCatalogName: section.assetCatalogName,
                        emojiFallback: section.emojiFallback,
                        width: medallion * 0.68,
                        height: medallion * 0.68
                    )
                }
                .frame(width: medallion, height: medallion)
                Text(section.title)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.buttonLabel)
                    .opacity(isSelected ? 1 : 0.72)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(SugarWorkshopPrimarySectionTabPressStyle())
        .animation(SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.tabSelection, reduceMotion: reduceMotion, calm: calmAnimation), value: isSelected)
        .accessibilityLabel(section.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
