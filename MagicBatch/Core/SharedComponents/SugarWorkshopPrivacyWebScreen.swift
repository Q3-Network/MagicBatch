import SwiftUI
import UIKit
import WebKit

protocol SugarWorkshopExternalDocumentLocation {
    var remotePolicyURL: URL? { get }
}

struct SugarWorkshopBundledPrivacyLocation: SugarWorkshopExternalDocumentLocation {
    var remotePolicyURL: URL? { nil }
}

enum SugarWorkshopPrivacyHTML {
    static let body = """
    <html><head><meta name="viewport" content="width=device-width, initial-scale=1">
    <style>body{font-family:-apple-system;background:#FFF4DC;color:#536FC4;padding:24px;}h1{font-size:28px;}p{font-size:17px;line-height:1.45;}</style>
    </head><body>
    <h1>Privacy Policy</h1>
    <p>Magic Batch stores recipes, pantry records, shopping lists, and game progress on this device.</p>
    <p>The app does not use an account, does not show advertisements, and does not send your recipes or progress to a server.</p>
    <p>Recipe photos you choose stay in the app storage on this device until you delete the recipe or erase workshop data.</p>
    <p>You can remove every saved record from Settings with Delete all data.</p>
    </body></html>
    """
}

struct SugarWorkshopPrivacyWebView: UIViewRepresentable {
    let location: SugarWorkshopExternalDocumentLocation

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.isOpaque = false
        view.backgroundColor = .clear
        if let remotePolicyURL = location.remotePolicyURL {
            view.load(URLRequest(url: remotePolicyURL))
        } else {
            view.loadHTMLString(SugarWorkshopPrivacyHTML.body, baseURL: nil)
        }
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct SugarWorkshopPrivacyScreen: View {
    var onBack: () -> Void
    private let location = SugarWorkshopBundledPrivacyLocation()

    var body: some View {
        VStack(spacing: 0) {
            SugarWorkshopFixedHeader(title: "Privacy Policy", onBack: onBack)
            SugarWorkshopPrivacyWebView(location: location)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sugarWorkshopScreenBackground()
        .toolbar(.hidden, for: .navigationBar)
    }
}
