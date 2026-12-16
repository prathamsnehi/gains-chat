import SwiftUI
import UIKit

/// Observe taps without competing with List's row selection, scrolling or text editing.
struct KeyboardDismissal: UIViewRepresentable {
    func makeUIView(context: Context) -> Observer { Observer() }
    func updateUIView(_ view: Observer, context: Context) {}

    final class Observer: UIView, UIGestureRecognizerDelegate {
        private weak var editor: UIView?
        private lazy var tap: UITapGestureRecognizer = {
            let gesture = UITapGestureRecognizer(target: self, action: #selector(dismiss))
            gesture.cancelsTouchesInView = false
            gesture.delaysTouchesEnded = false
            gesture.delegate = self
            return gesture
        }()

        override func didMoveToWindow() {
            super.didMoveToWindow()
            tap.view?.removeGestureRecognizer(tap)
            NotificationCenter.default.removeObserver(self)
            guard window != nil else { return }
            for name in [UITextView.textDidBeginEditingNotification, UITextField.textDidBeginEditingNotification] {
                NotificationCenter.default.addObserver(self, selector: #selector(began), name: name, object: nil)
            }
            for name in [UITextView.textDidEndEditingNotification, UITextField.textDidEndEditingNotification] {
                NotificationCenter.default.addObserver(self, selector: #selector(ended), name: name, object: nil)
            }
        }

        @objc private func began(_ note: Notification) {
            guard let view = note.object as? UIView, view.window === window else { return }
            editor = view
            window?.addGestureRecognizer(tap)
        }

        @objc private func ended(_ note: Notification) {
            guard note.object as? UIView === editor else { return }
            editor = nil
            tap.view?.removeGestureRecognizer(tap)
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let editor, !editor.bounds.contains(touch.location(in: editor)) else { return false }
            var target = touch.view
            while let view = target {
                if view is UITextInput || view is UISearchBar { return false }
                target = view.superview
            }
            return true
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

        @objc private func dismiss() {
            editor?.resignFirstResponder()
        }
    }
}
