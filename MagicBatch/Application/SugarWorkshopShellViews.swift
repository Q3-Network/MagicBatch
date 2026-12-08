import SwiftUI
import Combine

@main
struct MagicBatchApp: App {
    @StateObject private var container = SugarWorkshopDependencyContainer()

    var body: some Scene {
        WindowGroup {
            SugarWorkshopRootView()
                .environmentObject(container)
                .environmentObject(container.applicationState)
                .environmentObject(container.keyboardRelay)
                .environment(\.sugarWorkshopCalmAnimation, container.applicationState.calmAnimationEnabled)
                .background(SugarWorkshopSemanticColor.screenBackground.ignoresSafeArea())
        }
    }
}

struct SugarWorkshopRootView: View {
    @EnvironmentObject private var container: SugarWorkshopDependencyContainer
    @EnvironmentObject private var applicationState: SugarWorkshopApplicationState
    @StateObject private var launch = SugarWorkshopLaunchPresenter()

    var body: some View {
        launched
            .onAppear { launch.start(container: container) }
            .environment(\.sugarWorkshopCalmAnimation, applicationState.calmAnimationEnabled)
            .animation(SugarWorkshopMotion.sheetAppearance, value: applicationState.activeSheet)
    }

    @ViewBuilder
    private var launched: some View {
        switch launch.phase {
        case .splash:
            SugarWorkshopSplashScreen(presenter: launch)
        case .onboarding:
            SugarWorkshopOnboardingScreen(onFinished: launch.finishOnboarding)
        case .ready:
            SugarWorkshopMainShell()
        }
    }
}

struct SugarWorkshopMainShell: View {
    @EnvironmentObject private var applicationState: SugarWorkshopApplicationState

    var body: some View {
        VStack(spacing: 0) {
            SugarWorkshopSectionHost(section: applicationState.section)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            SugarWorkshopTabBar(selection: $applicationState.section)
        }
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
        case .progress: SugarWorkshopNavigationHost(section: .progress) { SugarWorkshopProgressScreen() }
        }
    }
}

struct SugarWorkshopNavigationHost<Root: View>: View {
    let section: SugarWorkshopPrimarySection
    @EnvironmentObject private var applicationState: SugarWorkshopApplicationState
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
            SugarWorkshopDessertDetailScreen(dessertIdentifier: identifier)
        case .recipeDetail(let identifier):
            SugarWorkshopRecipeDetailScreen(recipeIdentifier: identifier)
        case .portionScaler(let identifier):
            SugarWorkshopPortionScreen(initialRecipeIdentifier: identifier)
        case .pantryDetail(let identifier):
            SugarWorkshopPantryDetailScreen(itemIdentifier: identifier)
        case .shoppingBoard:
            SugarWorkshopShoppingScreen()
        case .achievementWall:
            SugarWorkshopAchievementScreen()
        }
    }
}

struct SugarWorkshopSheetHost: View {
    let sheet: SugarWorkshopSheet
    @EnvironmentObject private var applicationState: SugarWorkshopApplicationState
    @State private var showPrivacy = false

    var body: some View { hosted }

    @ViewBuilder
    private var hosted: some View {
        if showPrivacy {
            SugarWorkshopPrivacyScreen(onBack: { showPrivacy = false })
        } else {
            sheetBody
        }
    }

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
        }
    }
}

struct SugarWorkshopTabBar: View {
    @Binding var selection: SugarWorkshopPrimarySection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    var body: some View {
        HStack(spacing: 0) {
            ForEach(SugarWorkshopPrimarySection.allCases) { section in
                SugarWorkshopTabItem(section: section, isSelected: selection == section) {
                    withAnimation(SugarWorkshopMotion.resolved(SugarWorkshopMotion.tabSelection, reduceMotion: reduceMotion, calm: calmAnimation)) {
                        selection = section
                    }
                }
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.compact)
        .padding(.top, SugarWorkshopSpacing.compact)
        .padding(.bottom, SugarWorkshopSpacing.regular)
        .background {
            tabBackground.ignoresSafeArea(edges: .bottom)
        }
        .sugarWorkshopSoftLift()
        .accessibilityElement(children: .contain)
    }

    private var tabBackground: some View {
        RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.tabBar, style: .continuous)
            .fill(SugarWorkshopSemanticColor.tabBarSurface)
            .overlay(tabArtwork)
            .padding(.horizontal, SugarWorkshopSpacing.compact)
    }

    @ViewBuilder
    private var tabArtwork: some View {
        if SugarWorkshopAssetProvider.bundledImage(named: "SugarWorkshopTabBarBackground") != nil {
            SugarWorkshopAssetSlot(
                assetCatalogName: "SugarWorkshopTabBarBackground",
                emojiFallback: "",
                width: 280,
                height: SugarWorkshopSpacing.tabBarHeight,
                contentMode: .fill
            )
            .clipShape(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.tabBar, style: .continuous))
            .allowsHitTesting(false)
        }
    }
}

struct SugarWorkshopTabItem: View {
    let section: SugarWorkshopPrimarySection
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: SugarWorkshopSpacing.tiny) {
                SugarWorkshopAssetSlot(
                    assetCatalogName: isSelected ? section.selectedAssetCatalogName : section.assetCatalogName,
                    emojiFallback: section.emojiFallback,
                    width: 28,
                    height: 28,
                    isSelected: isSelected
                )
                Text(section.title)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, SugarWorkshopSpacing.tiny)
            .background(
                RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.chip, style: .continuous)
                    .fill(isSelected ? SugarWorkshopSemanticColor.selectedTab : Color.clear)
            )
        }
        .buttonStyle(SugarWorkshopTabItemPressStyle())
        .accessibilityLabel(section.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
