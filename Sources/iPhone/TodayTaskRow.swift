import BernaDesignSystem
import SwiftUI

/// Where a scheduled, unfinished task stands against the clock.
enum TimeMark {
    /// On the schedule right now.
    case now
    /// The first one still to come, while nothing is on right now.
    case next
    /// Its time is over and it is not done.
    case late
}

/// One task: tap the tick to tick it and the name to edit it; swipe left to delete it, right to
/// move it to tomorrow; press and hold to drag it to another place, also another project. No
/// menu (Nace, 2026-12-08). In focus the whole row only ticks.
/// A scheduled task shows its start.
struct TodayTaskRow: View {
    let task: PlanTask
    /// Where the task stands against the clock, if it is scheduled and not done.
    var mark: TimeMark?

    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var list: TodayList
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isEditing: Bool { list.editingID == task.id }
    private var isDragged: Bool { list.drag?.id == task.id }
    private var isFocus: Bool { store.isFocusing }
    /// One size in and out of focus, so the list does not jump when focus starts.
    private var titleFont: Font { BernaFont.callout }
    /// The name's colour out of focus and in it.
    private func titleColor(inFocus: Bool) -> Color {
        if task.isDone { return BernaColor.textTertiary }
        return inFocus ? BernaColor.textSecondary : BernaColor.textPrimary
    }

    var body: some View {
        // In focus a task is only ticked: no swipe, no menu, no dragging (Nace, 2026-12-07).
        // A swipe to the left uncovers "Delete", as in Reminders, a swipe to the right "Tomorrow";
        // a long swipe does it at once (Nace, 2026-12-08).
        BernaSwipeRow(
            id: task.id,
            openID: $list.swipedID,
            isEnabled: !isEditing && !isFocus && list.drag == nil,
            leading: BernaSwipeAction("Tomorrow", action: moveToTomorrow),
            trailing: BernaSwipeAction("Delete", tone: .destructive, action: delete)
        ) {
            label
                .onTapGesture { if !isEditing { tap(onTick: false) } }
                // A ticked task that is about to leave is not lifted: its row would go from under the finger.
                .gesture(HoldPan(isEnabled: !isEditing && !isFocus && !list.leaving.contains(task.id)) { y in lift(at: y) } onMoved: { y in
                    list.heldAt = .now
                    list.drag(to: y, in: store)
                } onEnded: { isDropped in
                    ended(isDropped: isDropped)
                })
        }
        // While dragged, the task floats under the finger: its row is left empty, and closes once
        // the rows have made room for it elsewhere.
        .opacity(isDragged ? 0 : 1)
        .frame(height: isDragged && list.target != nil ? 0 : nil, alignment: .top)
        .clipped()
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(TodayList.space)) } action: {
            list.frames[.task(task.id)] = $0
        }
        .onDisappear { list.frames[.task(task.id)] = nil }
        // What the list scrolls to while the name is edited.
        .id(Slot.task(task.id))
        .containerValue(\.bernaDividerInset, PhoneMetrics.textInset)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(task.title)
        .accessibilityValue(accessibilityStatus)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { toggle() }
        .accessibilityAction(named: "Rename") { if !isFocus { list.editingID = task.id } }
    }

    /// Deletes the task; "Undo" brings it back for a few seconds.
    private func delete() {
        let saved = task, index = store.taskIndex(task.id) ?? 0
        list.swipedID = nil
        withAnimation(phoneMotion(BernaMotion.standard)) { store.deleteTask(task.id) }
        list.offerUndo("Task deleted", for: saved.id) { [store] in store.restoreTask(saved, at: index) }
    }

    /// To tomorrow's list; "Undo" brings it back for a few seconds.
    private func moveToTomorrow() {
        let saved = task
        list.swipedID = nil
        withAnimation(phoneMotion(BernaMotion.standard)) { store.moveTaskToNextDay(task.id) }
        list.offerUndo("Moved to tomorrow", for: saved.id) { [store] in store.putBack(saved) }
    }

    /// A press and hold lifts the task, as in Reminders: it floats under the finger.
    private func lift(at y: CGFloat) {
        guard let frame = list.frames[.task(task.id)] else { return }
        list.heldAt = .now
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(phoneMotion(BernaMotion.fast)) {
            list.swipedID = nil
            list.drag = (task.id, y, y - frame.minY, frame)
        }
    }

    /// The finger is up: the task lands. A press that was taken away (a call, an alert) drops nothing.
    private func ended(isDropped: Bool) {
        list.heldAt = .now
        guard isDragged else { return }
        if !isDropped { list.target = nil }
        withAnimation(phoneMotion(BernaMotion.standard)) { list.drop(in: store) }
    }

    /// The tick ticks; the name opens for editing, as in Reminders. In focus the whole row ticks.
    private func tap(onTick: Bool) {
        // Lifting the finger after a press and hold is not a tap.
        guard list.heldAt.map({ Date.now.timeIntervalSince($0) > 0.3 }) ?? true else { return }
        // A tap first closes what a swipe left open.
        guard list.swipedID == nil else {
            list.swipedID = nil
            return
        }
        if isFocus || onTick {
            toggle()
        } else {
            list.editingID = task.id
        }
    }

    private func toggle() {
        let wasDone = task.isDone, id = task.id
        withAnimation(phoneMotion(BernaMotion.standard)) { store.toggleDone(id) }
        // A tick stays a moment, struck through, and can be undone; a tick taken back in that
        // moment keeps the task in the list, and its "Undo" goes.
        if wasDone {
            list.leaving.remove(id)
            if list.undo?.taskID == id { list.undo = nil }
        } else {
            list.ticked(id) { [store] in
                if store.task(id)?.isDone == true { store.toggleDone(id) }
            }
        }
    }

    private var label: some View {
        HStack(spacing: BernaSpacing.md) {
            check

            VStack(alignment: .leading, spacing: BernaSpacing.xxs) {
                if isEditing {
                    BernaRenameField(task.title, placeholder: "Task name", font: titleFont) {
                        store.rename(task.id, to: $0)
                    } onEnd: {
                        list.editingID = nil
                    }
                } else {
                    Text(task.title)
                        .font(titleFont)
                        .strikethrough(task.isDone)
                        .bernaColorFade(isFocus, normal: titleColor(inFocus: false), muted: titleColor(inFocus: true))
                        .multilineTextAlignment(.leading)
                }
                // At the largest text sizes the time goes under the name, which keeps the width.
                if typeSize.isAccessibilitySize, let start = task.start { timeLabel(start) }
            }
            // The name takes all the room the row has before it wraps.
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)

            if !typeSize.isAccessibilitySize, let start = task.start {
                timeLabel(start)
            }
        }
        .padding(.horizontal, BernaSpacing.lg)
        // One height in and out of focus, so the list stays put when focus starts.
        .padding(.vertical, BernaSpacing.md)
        .frame(minHeight: BernaSize.rowMinHeight)
        .contentShape(Rectangle())
    }

    /// "Now" or "Next" in the accent and the start time; a late task's time in the warning
    /// colour. All grey in focus, where the orb is the only colour on screen.
    private func timeLabel(_ start: Double) -> some View {
        BernaTimeLabel(
            DayPlan.timeLabel(start),
            badge: markLabel,
            tone: mark == .late ? .warning : markLabel == nil ? .normal : .accent,
            isMuted: isFocus
        )
    }

    /// Done or not, and where it stands against the clock, for VoiceOver.
    private var accessibilityStatus: String {
        var parts = [task.isDone ? "Done" : "Not done"]
        if let markLabel { parts.append(markLabel) } else if mark == .late { parts.append("Late") }
        if let start = task.start { parts.append(DayPlan.timeLabel(start)) }
        return parts.joined(separator: ", ")
    }

    private var markLabel: String? {
        switch mark {
        case .now: "Now"
        case .next: "Next"
        case .late, nil: nil
        }
    }

    private var check: some View {
        // In focus the tick has no colour: the orb is the only accent on screen.
        BernaTick(isOn: task.isDone, isMuted: isFocus)
        // A finger-sized target around the tick; a tap on it ticks, a tap on the name edits.
        .contentShape(Rectangle().inset(by: -BernaSpacing.md))
        .onTapGesture { if !isEditing { tap(onTick: true) } }
        .accessibilityHidden(true)
    }
}
