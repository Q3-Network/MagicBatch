import SwiftUI
import Combine
import UIKit

struct SugarWorkshopKeyboardDismissAnchor: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            SugarWorkshopKeyboardDismissInstaller.attach(to: uiView.window)
        }
    }
}

enum SugarWorkshopKeyboardDismissInstaller {
    static func attach(to window: UIWindow?) {
        guard let window else { return }
        let alreadyInstalled = window.gestureRecognizers?.contains { $0.name == SugarWorkshopKeyboardDismissRelay.gestureName } == true
        guard alreadyInstalled == false else { return }
        let tap = UITapGestureRecognizer(
            target: SugarWorkshopKeyboardDismissRelay.shared,
            action: #selector(SugarWorkshopKeyboardDismissRelay.dismissKeyboard)
        )
        tap.cancelsTouchesInView = false
        tap.delegate = SugarWorkshopKeyboardDismissRelay.shared
        tap.name = SugarWorkshopKeyboardDismissRelay.gestureName
        window.addGestureRecognizer(tap)
    }
}

final class SugarWorkshopKeyboardDismissRelay: NSObject, UIGestureRecognizerDelegate {
    static let shared = SugarWorkshopKeyboardDismissRelay()
    static let gestureName = "sugarWorkshopOutsideTapDismissesKeyboard"

    @objc nonisolated func dismissKeyboard() {
        DispatchQueue.main.async {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }

    nonisolated func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }

    nonisolated func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        MainActor.assumeIsolated {
            var current = touch.view
            while let view = current {
                if view is UITextField || view is UITextView {
                    return false
                }
                current = view.superview
            }
            return true
        }
    }
}

final class SugarWorkshopKeyboardHeightRelay: ObservableObject {
    @Published var overlap: CGFloat = 0
    private var tokens: [NSObjectProtocol] = []
    private static weak var active: SugarWorkshopKeyboardHeightRelay?

    init() {
        Self.active = self
        let center = NotificationCenter.default
        tokens.append(center.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main) { notification in
            let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect ?? .zero
            Task { @MainActor in
                let screenHeight = UIScreen.main.bounds.height
                let overlap = max(0, screenHeight - frame.minY)
                let resolved = overlap >= screenHeight ? 0 : overlap
                SugarWorkshopKeyboardHeightRelay.active?.overlap = resolved
            }
        })
        tokens.append(center.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in
                SugarWorkshopKeyboardHeightRelay.active?.overlap = 0
            }
        })
    }
}

extension View {
    func sugarWorkshopDismissKeyboardOnOutsideTap() -> some View {
        background(SugarWorkshopKeyboardDismissAnchor())
    }
}
