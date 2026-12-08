import SwiftUI
import Combine

struct SugarWorkshopSettingsScreen: View {
    var onPrivacy: () -> Void
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @EnvironmentObject private var applicationState: SugarWorkshopLiveNavigationSession
    @EnvironmentObject private var keyboardRelay: SugarWorkshopKeyboardHeightRelay
    @State private var workshopName = ""
    @State private var haptics = true
    @State private var calm = false
    @State private var confirmErase = false
    @State private var failure = ""
    @State private var notice = ""

    var body: some View {
        SugarWorkshopScreenScaffold(title: "Settings", onBack: { applicationState.activeSheet = nil }) {
            settingsBody.padding(.bottom, keyboardRelay.overlap)
        }
        .onAppear(perform: load)
        .overlay { eraseOverlay }
        .sugarWorkshopDismissKeyboardOnOutsideTap()
    }

    private var settingsBody: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.generous) {
            SugarWorkshopTextWell(title: "Workshop name", text: $workshopName)
            SugarWorkshopPrimaryButton(title: "Save name") { saveName() }
            SugarWorkshopSwitchControl(title: "Haptic feedback", detail: "Light taps when a chain grows or a batch is saved.", isOn: $haptics)
                .onChange(of: haptics) { value in
                    container.preferences.hapticFeedbackEnabled = value
                    applicationState.hapticFeedbackEnabled = value
                }
            SugarWorkshopSwitchControl(title: "Calm animations", detail: "Keeps motion still, in addition to the system Reduce Motion setting.", isOn: $calm)
                .onChange(of: calm) { value in
                    container.preferences.calmAnimationEnabled = value
                    applicationState.calmAnimationEnabled = value
                }
            Button(action: onPrivacy) {
                Text("Privacy Policy")
                    .font(SugarWorkshopTypography.buttonLabel())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .frame(maxWidth: .infinity)
                    .frame(height: SugarWorkshopSpacing.buttonHeight)
                    .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.button, style: .continuous).fill(SugarWorkshopSemanticColor.raisedSurface))
            }
            .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            Button("Delete all data") { confirmErase = true }
                .font(SugarWorkshopTypography.buttonLabel())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .frame(maxWidth: .infinity)
                .frame(height: SugarWorkshopSpacing.buttonHeight)
                .background(RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.button, style: .continuous).fill(SugarWorkshopSemanticColor.destructive))
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            if failure.isEmpty == false { SugarWorkshopFailureBanner(message: failure) }
            if notice.isEmpty == false {
                Text(notice).font(SugarWorkshopTypography.bodyReading()).foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            }
        }
        .padding(.horizontal, SugarWorkshopSpacing.comfortable)
        .padding(.top, SugarWorkshopSpacing.regular)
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
        workshopName = container.preferences.workshopDisplayName
        haptics = container.preferences.hapticFeedbackEnabled
        calm = container.preferences.calmAnimationEnabled
    }

    private func saveName() {
        let trimmed = workshopName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            failure = "Name your workshop to continue."
            return
        }
        container.preferences.workshopDisplayName = trimmed
        applicationState.workshopName = trimmed
        failure = ""
        notice = "Workshop name saved."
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
