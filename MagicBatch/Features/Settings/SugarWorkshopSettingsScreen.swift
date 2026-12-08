import SwiftUI
import Combine

struct SugarWorkshopSettingsScreen: View {
    var onPrivacy: () -> Void
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @State private var haptics = true
    @State private var confirmErase = false
    @State private var failure = ""
    @State private var notice = ""

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                settingsBody
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background { SugarWorkshopSceneBackground(assetCatalogName: "Candy Kitchen") }
        .onAppear(perform: load)
        .overlay { eraseOverlay }
        .sugarWorkshopDismissKeyboardOnOutsideTap()
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button { applicationState.activeSheet = nil } label: {
                Text("‹")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(SugarWorkshopColorPalette.berryPink))
                    .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 2))
            }
            .buttonStyle(SugarWorkshopCapsulePressButtonStyle())
            .accessibilityLabel("Back")
            Text("Settings")
                .font(SugarWorkshopTypography.titleSection())
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
            Spacer()
            SugarWorkshopAssetSlot(assetCatalogName: "Candy", emojiFallback: "", width: 36, height: 36)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(Capsule().fill(SugarWorkshopColorPalette.vanilla.opacity(0.96)))
        .overlay(Capsule().stroke(Color.white.opacity(0.85), lineWidth: 2))
        .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.18), radius: 6, y: 4)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var settingsBody: some View {
        VStack(spacing: 16) {
            settingsCard {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("Game preferences", subtitle: "Play your way", asset: "Candy")
                    settingsSwitch(title: "Haptic feedback", detail: "Light taps when a chain grows or a batch is saved.", isOn: $haptics)
                        .onChange(of: haptics) { value in
                            container.preferences.hapticFeedbackEnabled = value
                            applicationState.hapticFeedbackEnabled = value
                        }
                }
            }
            settingsCard {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("More", subtitle: "Privacy and data", asset: "Blueberry")
                    Button(action: onPrivacy) {
                        HStack {
                            Text("Privacy Policy")
                            Spacer()
                            Text("›").font(.system(size: 25, weight: .bold))
                        }
                        .font(SugarWorkshopTypography.buttonLabel())
                        .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                        .padding(.horizontal, 16).frame(minHeight: 52)
                        .background(Capsule().fill(SugarWorkshopColorPalette.vanilla.opacity(0.65)))
                    }
                    .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
                    Button { confirmErase = true } label: {
                        Text("Delete all data")
                            .font(SugarWorkshopTypography.buttonLabel())
                            .foregroundStyle(SugarWorkshopColorPalette.raspberry)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Capsule().stroke(SugarWorkshopColorPalette.raspberry.opacity(0.5), lineWidth: 2))
                    }
                    .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
                }
            }
            if !failure.isEmpty { SugarWorkshopFailureBanner(message: failure) }
            if !notice.isEmpty {
                Text(notice)
                    .font(SugarWorkshopTypography.bodyReading())
                    .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 18).fill(SugarWorkshopColorPalette.cream))
            }
        }
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(SugarWorkshopColorPalette.cream.opacity(0.97))
                    .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.white.opacity(0.85), lineWidth: 2))
                    .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.18), radius: 7, y: 5)
            }
    }

    private func sectionTitle(_ title: String, subtitle: String, asset: String) -> some View {
        HStack(spacing: 10) {
            SugarWorkshopAssetSlot(assetCatalogName: asset, emojiFallback: "", width: 34, height: 34)
                .frame(width: 48, height: 48)
                .background(Circle().fill(SugarWorkshopColorPalette.berryPink.opacity(0.6)))
                .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 2))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(SugarWorkshopTypography.titleCard())
                Text(subtitle).font(SugarWorkshopTypography.captionQuiet()).opacity(0.7)
            }
            .foregroundStyle(SugarWorkshopColorPalette.cocoa)
            Spacer(minLength: 0)
        }
    }

    private func settingsSwitch(title: String, detail: String, isOn: Binding<Bool>) -> some View {
        Button { isOn.wrappedValue.toggle() } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(SugarWorkshopTypography.buttonLabel())
                    Text(detail).font(SugarWorkshopTypography.captionQuiet()).opacity(0.7)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Text(isOn.wrappedValue ? "On" : "Off")
                    .font(SugarWorkshopTypography.labelCompact())
                    .frame(width: 50, height: 32)
                    .background(Capsule().fill(isOn.wrappedValue ? SugarWorkshopColorPalette.goldenCaramel : SugarWorkshopColorPalette.frosting))
                    .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 2))
            }
            .foregroundStyle(SugarWorkshopColorPalette.cocoa)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 18).fill(SugarWorkshopColorPalette.frosting.opacity(0.75)))
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
        .accessibilityLabel(title)
        .accessibilityValue(isOn.wrappedValue ? "On" : "Off")
    }

    @ViewBuilder
    private var eraseOverlay: some View {
        if confirmErase {
            SugarWorkshopConfirmationOverlay(
                title: "Delete all data",
                message: "This removes recipes, pantry items, shopping lists, photos, and game progress from this device.",
                confirmTitle: "Delete all data",
                onConfirm: erase,
                onCancel: { confirmErase = false }
            )
        }
    }

    private func load() {
        haptics = container.preferences.hapticFeedbackEnabled
    }

    private func erase() {
        do {
            try container.eraseAll()
            confirmErase = false
            failure = ""
            notice = "Workshop data was removed."
            load()
        } catch {
            failure = error.localizedDescription
        }
    }
}
