import SwiftUI

/// A press and hold, and the finger's way from there. A UIKit recognizer: it leaves the list
/// free to scroll until the hold has begun, which a SwiftUI gesture did not.
struct HoldPan: UIGestureRecognizerRepresentable {
    let isEnabled: Bool
    /// Where the hold began: its height in the list.
    let onBegan: (_ y: CGFloat) -> Void
    /// Where the finger is in the list.
    let onMoved: (_ y: CGFloat) -> Void
    /// `isDropped`: the finger was lifted, the press was not taken away.
    let onEnded: (_ isDropped: Bool) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let press = UILongPressGestureRecognizer()
        press.minimumPressDuration = 0.4
        return press
    }

    func updateUIGestureRecognizer(_ press: UILongPressGestureRecognizer, context: Context) {
        press.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ press: UILongPressGestureRecognizer, context: Context) {
        let point = context.converter.location(in: .named(TodayList.space))
        switch press.state {
        case .began: onBegan(point.y)
        case .changed: onMoved(point.y)
        case .ended: onEnded(true)
        case .cancelled, .failed: onEnded(false)
        default: break
        }
    }
}
