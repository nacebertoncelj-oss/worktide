import BernaDesignSystem
import SwiftUI

/// A swipe to the left uncovers "Delete", as in Reminders; a long swipe deletes at once. A swipe
/// to the right uncovers "Tomorrow"; a long swipe moves the task there at once (Nace, 2026-12-08).
struct SwipeActions<Content: View>: View {
    let id: PlanTask.ID
    let isEnabled: Bool
    let onDelete: () -> Void
    let onTomorrow: () -> Void
    @ViewBuilder let content: Content

    @EnvironmentObject private var list: TodayList
    @Environment(\.bernaTheme) private var theme
    /// How far the row is pushed: to the left negative, to the right positive.
    @State private var offset: CGFloat = 0
    /// Where the row was when the swipe began.
    @State private var start: CGFloat?
    @State private var width: CGFloat = 0

    var body: some View {
        content
            .offset(x: offset)
            // Only while uncovered: a hidden button still takes taps through the row's edge.
            .background(alignment: .trailing) {
                if offset < 0 {
                Button(action: onDelete) {
                    Text("Delete")
                        .font(BernaFont.subheadlineStrong)
                        .foregroundStyle(BernaColor.danger)
                        .fixedSize()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(BernaColor.fill)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(width: -offset)
                .clipped()
                }
            }
            .background(alignment: .leading) {
                if offset > 0 {
                Button(action: onTomorrow) {
                    Text("Tomorrow")
                        .font(BernaFont.subheadlineStrong)
                        .foregroundStyle(theme.accentText)
                        .fixedSize()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(BernaColor.fill)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(width: offset)
                .clipped()
                }
            }
            .clipped()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .gesture(
                SwipePan(isEnabled: isEnabled) { translation in
                    let from = start ?? offset
                    start = from
                    offset = from + translation
                } onEnded: { velocity in
                    start = nil
                    if offset < -width * 0.6 {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = -width }
                        onDelete()
                    } else if offset > width * 0.6 {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = width }
                        onTomorrow()
                    } else if offset < -PhoneMetrics.deleteWidth / 2 || offset <= 0 && velocity < -500 {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = -PhoneMetrics.deleteWidth }
                        list.swipedID = id
                    } else if offset > PhoneMetrics.deleteWidth / 2 || offset >= 0 && velocity > 500 {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = PhoneMetrics.deleteWidth }
                        list.swipedID = id
                    } else {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = 0 }
                        if list.swipedID == id { list.swipedID = nil }
                    }
                }
            )
            // Another row was swiped, or something else was tapped: this one closes.
            .onChange(of: list.swipedID) { _, swiped in
                if swiped != id, offset != 0 { withAnimation(phoneMotion(BernaMotion.fast)) { offset = 0 } }
            }
    }
}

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

/// A sideways drag that leaves up-and-down drags to the list's scrolling.
private struct SwipePan: UIGestureRecognizerRepresentable {
    let isEnabled: Bool
    let onChanged: (CGFloat) -> Void
    /// With the speed to the side, in points a second.
    let onEnded: (CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
        context.coordinator.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        case .changed: onChanged(pan.translation(in: pan.view).x)
        case .ended, .cancelled, .failed: onEnded(pan.velocity(in: pan.view).x)
        default: break
        }
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var isEnabled = true

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard isEnabled, let pan = recognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }
}
