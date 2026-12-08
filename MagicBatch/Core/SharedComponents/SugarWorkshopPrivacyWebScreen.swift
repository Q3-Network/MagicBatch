import SwiftUI
import UIKit
import WebKit

enum SugarWorkshopPrivacyEndpoint {
    static let url = URL(string: "https://biodevelop.pro/policy/privacy")!
}

struct SugarWorkshopPrivacyWebView: UIViewRepresentable {
    let onClose: () -> Void

    static func isLocalhostRedirect(_ url: URL?) -> Bool {
        guard let host = url?.host?.lowercased() else { return false }
        return host == "localhost" || host == "127.0.0.1" || host == "::1" || host == "[::1]"
    }

    func makeCoordinator() -> Coordinator { Coordinator(onClose: onClose) }

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.navigationDelegate = context.coordinator
        view.isOpaque = false
        view.backgroundColor = .clear
        view.load(URLRequest(url: SugarWorkshopPrivacyEndpoint.url))
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        private let onClose: () -> Void

        init(onClose: @escaping () -> Void) {
            self.onClose = onClose
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard SugarWorkshopPrivacyWebView.isLocalhostRedirect(navigationAction.request.url) else {
                decisionHandler(.allow)
                return
            }
            decisionHandler(.cancel)
            onClose()
        }
    }
}

struct SugarWorkshopPrivacyScreen: View {
    var onBack: () -> Void

    var body: some View {
        SugarWorkshopPrivacyWebView(onClose: onBack)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sugarWorkshopScreenBackground()
        .toolbar(.hidden, for: .navigationBar)
    }
}
