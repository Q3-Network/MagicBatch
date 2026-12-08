import SwiftUI
import Combine

struct SugarWorkshopSplashScreen: View {
    @ObservedObject var presenter: SugarWorkshopLaunchPresenter
    @EnvironmentObject private var container: SugarWorkshopRuntimeDependencyGraph
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation
    @State private var appeared = false
    @State private var floating = false

    private var motionAllowed: Bool { !reduceMotion && !calmAnimation }

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                Group {
                    if verticalSizeClass == .compact {
                        HStack(spacing: SugarWorkshopSpacing.comfortable) {
                            artwork(size: min(geometry.size.height * 0.62, 220))
                            details
                        }
                    } else {
                        VStack(spacing: SugarWorkshopSpacing.regular) {
                            SugarWorkshopGameLogo()
                            artwork(size: min(geometry.size.width * 0.76, 300))
                            details
                        }
                    }
                }
                .frame(maxWidth: 480)
                .padding(.horizontal, SugarWorkshopSpacing.comfortable)
                .padding(.vertical, SugarWorkshopSpacing.regular)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
        }
        .background {
            SugarWorkshopSceneBackground(assetCatalogName: "Fruit Garden", softensDetail: false)
                .overlay {
                    LinearGradient(colors: [SugarWorkshopColorPalette.cocoa.opacity(0.26), SugarWorkshopColorPalette.raspberry.opacity(0.38), SugarWorkshopColorPalette.cocoa.opacity(0.55)], startPoint: .top, endPoint: .bottom)
                        .ignoresSafeArea()
                }
        }
        .onAppear {
            withAnimation(motionAllowed ? .spring(response: 0.55, dampingFraction: 0.72) : nil) { appeared = true }
            if motionAllowed { floating = true }
        }
    }

    private func artwork(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(SugarWorkshopColorPalette.vanilla.opacity(0.28))
                .frame(width: size * 0.78, height: size * 0.78)
                .overlay(Circle().stroke(Color.white.opacity(0.55), lineWidth: 2))
            SugarWorkshopFittedCatalogImage(assetCatalogName: "Splash Screen", height: size, emojiFallback: "🍰")
                .frame(width: size, height: size)
                .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.38), radius: 14, y: 9)
                .rotationEffect(.degrees(floating ? 2 : -2))
                .offset(y: floating ? -5 : 4)
                .animation(motionAllowed ? .easeInOut(duration: 1.5).repeatForever(autoreverses: true) : nil, value: floating)
            SugarWorkshopAssetSlot(assetCatalogName: "SugarWorkshopStatStars", emojiFallback: "✨", width: 30, height: 30)
                .scaleEffect(floating ? 1.18 : 0.8)
                .offset(x: -size * 0.37, y: -size * 0.25)
                .animation(motionAllowed ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true) : nil, value: floating)
            SugarWorkshopAssetSlot(assetCatalogName: "Candy", emojiFallback: "🍬", width: 40, height: 40)
                .rotationEffect(.degrees(floating ? 12 : -10))
                .offset(x: size * 0.38, y: -size * 0.12)
                .animation(motionAllowed ? .easeInOut(duration: 1.5).repeatForever(autoreverses: true) : nil, value: floating)
        }
        .frame(width: size, height: size)
        .scaleEffect(appeared ? 1 : (motionAllowed ? 0.82 : 1))
        .opacity(appeared || !motionAllowed ? 1 : 0)
        .accessibilityHidden(true)
    }

    private var details: some View {
        VStack(spacing: SugarWorkshopSpacing.regular) {
            if verticalSizeClass == .compact { SugarWorkshopGameLogo() }
            Text("A little magic is on its way")
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopColorPalette.frosting)
                .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.75), radius: 3, y: 2)
                .multilineTextAlignment(.center)
            loadingBar
            if !presenter.failure.isEmpty {
                SugarWorkshopFailureBanner(message: presenter.failure)
                SugarWorkshopPrimaryButton(title: "Retry") { presenter.retry(container: container) }
            }
        }
        .frame(maxWidth: 310)
        .opacity(appeared || !motionAllowed ? 1 : 0)
        .offset(y: appeared || !motionAllowed ? 0 : 12)
    }

    private var loadingBar: some View {
        VStack(spacing: SugarWorkshopSpacing.compact) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(SugarWorkshopColorPalette.cocoa.opacity(0.35))
                    Capsule()
                        .fill(LinearGradient(colors: [SugarWorkshopColorPalette.berryPink, SugarWorkshopColorPalette.goldenCaramel], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(0, geometry.size.width * CGFloat(min(max(presenter.percent, 0), 100)) / 100))
                }
                .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: 2))
            }
            .frame(height: 14)
            .animation(motionAllowed ? .easeOut(duration: 0.16) : nil, value: presenter.percent)
            Text(presenter.failure.isEmpty ? "LOADING  \(presenter.percent)%" : "COULD NOT LOAD")
                .font(SugarWorkshopTypography.labelCompact())
                .foregroundStyle(SugarWorkshopColorPalette.frosting)
                .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(0.8), radius: 2, y: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading, \(presenter.percent) percent")
    }
}
