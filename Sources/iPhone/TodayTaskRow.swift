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

/// Where a scheduled task shows its time; chosen in Tweaks (Nace, 2026-12-22).
enum TaskTimePlacement: String, CaseIterable, Hashable {
    /// On the name's first line, at the right.
    case right
    /// On its own line under the name, smaller.
    case below

    var title: String {
        switch self {
        case .right: "Right"
        case .below: "Below"
        }
    }
}

/// How the active task's row is highlighted in focus; chosen in Tweaks (Nace, 2026-12-22: the
/// Hero 1 · Soft treatment, in place and at the same size). Only the active row changes.
enum ActiveTaskStyle: String, CaseIterable, Hashable {
    /// A faint grey fill across the row.
    case grey
    /// A faint blue tint and a soft blue edge inside the card; "Now" on a blue pill.
    case soft
    /// Only the faint blue tint; "Now" in blue.
    case softTint
    /// Only the soft blue edge; "Now" on a blue pill.
    case softEdge
    /// The faint blue tint and a short soft-blue line at the leading edge; "Now" in blue.
    case softAccent

    var title: String {
        switch self {
        case .grey: "Grey"
        case .soft: "Soft"
        case .softTint: "Soft tint"
        case .softEdge: "Soft edge"
        case .softAccent: "Soft accent"
        }
    }

    /// How "Now" is shown on the active row.
    var now: TaskTime.NowStyle {
        switch self {
        case .grey: .plain
        case .soft, .softEdge: .pill
        case .softTint, .softAccent: .accent
        }
    }
}

/// One task: tap the tick to tick it and the name to edit it; swipe left to delete it, right to
/// move it to tomorrow; press and hold to drag it to another place, also another project. No
/// menu (Nace, 2026-12-08). In focus the whole row only ticks.
/// A scheduled task shows its start and end. In focus the active task (on now) is highlighted
/// in its row: its name bright and a faint fill (Nace, 2026-12-22).
struct TodayTaskRow: View {
    let task: PlanTask
    /// Where the task stands against the clock, if it is scheduled and not done.
    var mark: TimeMark?
    /// In focus, the one task on now.
    var isActive = false

    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var list: TodayList
    @Environment(\.bernaTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("taskTime") private var timePlacement: TaskTimePlacement = .below
    @AppStorage("activeTask") private var activeStyle: ActiveTaskStyle = .soft
    @State private var name = ""
    @FocusState private var isFocused: Bool

    private var isEditing: Bool { list.editingID == task.id }
    private var isDragged: Bool { list.drag?.id == task.id }
    private var isFocus: Bool { store.isFocusing }
    /// One size in and out of focus, so the list does not jump when focus starts; the active
    /// task's name too, no bigger than the others (Nace, 2026-12-22).
    private var titleFont: Font { BernaFont.callout }
    /// The name's colour out of focus and in it: in focus grey, the active task's bright.
    private func titleColor(inFocus: Bool) -> Color {
        if task.isDone { return BernaColor.textTertiary }
        return inFocus && !isActive ? BernaColor.textSecondary : BernaColor.textPrimary
    }
    /// The time on its own line under the name: as chosen, and always at the largest text sizes,
    /// which keeps the name's width.
    private var timeBelow: Bool { timePlacement == .below || typeSize.isAccessibilitySize }

    var body: some View {
        // In focus a task is only ticked: no swipe, no menu, no dragging (Nace, 2026-12-07).
        SwipeActions(id: task.id, isEnabled: !isEditing && !isFocus && list.drag == nil) {
            delete()
        } onTomorrow: {
            moveToTomorrow()
        } content: {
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
        .accessibilityAction(named: "Move to Tomorrow") { if !isFocus { moveToTomorrow() } }
        .accessibilityAction(named: "Delete") { if !isFocus { delete() } }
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

    private func toggle() { list.toggle(task, in: store) }

    private var label: some View {
        HStack(spacing: BernaSpacing.md) {
            check

            VStack(alignment: .leading, spacing: BernaSpacing.xxs) {
                if isEditing {
                    TextField("Task name", text: $name)
                        .font(titleFont)
                        .foregroundStyle(BernaColor.textPrimary)
                        .tint(theme.accent)
                        .submitLabel(.done)
                        .focused($isFocused)
                        .onSubmit(rename)
                        .onAppear {
                            name = task.title
                            isFocused = true
                        }
                        .onChange(of: isFocused) { _, focused in
                            if !focused { rename() }
                        }
                } else {
                    Text(task.title)
                        .font(titleFont)
                        .strikethrough(task.isDone)
                        .focusFade(isFocus, normal: titleColor(inFocus: false), focus: titleColor(inFocus: true))
                        .multilineTextAlignment(.leading)
                }
                if timeBelow, let start = task.start { timeLabel(start) }
            }
            // The name takes all the room the row has before it wraps.
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)

            if !timeBelow, let start = task.start {
                timeLabel(start)
            }
        }
        .padding(.horizontal, BernaSpacing.lg)
        // One height in and out of focus, so the list stays put when focus starts.
        .padding(.vertical, BernaSpacing.md)
        .frame(minHeight: BernaSize.rowMinHeight)
        .background { highlight.opacity(isActive ? 1 : 0) }
        .contentShape(Rectangle())
    }

    /// The inset shape of the Soft styles: inside the card by `sm` on every side, so it keeps
    /// clear of the card's outline and of the lines between rows, its corners concentric with
    /// the card's.
    private var insetShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: BernaRadius.concentric(in: BernaRadius.xxl, inset: BernaSpacing.sm), style: .continuous)
    }

    /// The active task's highlight behind its row.
    @ViewBuilder private var highlight: some View {
        switch activeStyle {
        case .grey:
            // Edge to edge; the card clips it at its corners.
            BernaColor.fill
        case .soft:
            insetShape.fill(WorktideColor.accentTintFaint)
                .overlay { insetShape.strokeBorder(WorktideColor.accentEdgeSoft, lineWidth: BernaStroke.hairline) }
                .padding(BernaSpacing.sm)
        case .softTint:
            insetShape.fill(WorktideColor.accentTintFaint)
                .padding(BernaSpacing.sm)
        case .softEdge:
            insetShape.strokeBorder(WorktideColor.accentEdgeSoft, lineWidth: BernaStroke.hairline)
                .padding(BernaSpacing.sm)
        case .softAccent:
            insetShape.fill(WorktideColor.accentTintFaint)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(WorktideColor.accentEdgeSoft)
                        .frame(width: BernaStroke.mark)
                        .padding(.vertical, BernaSpacing.md)
                        .padding(.leading, BernaSpacing.xs)
                }
                .padding(BernaSpacing.sm)
        }
    }

    /// "Now" or "Next" and the start and end time.
    private func timeLabel(_ start: Double) -> some View {
        TaskTime(
            start: start, end: start + task.duration, mark: mark, isFocus: isFocus, isSmall: timeBelow,
            now: isActive ? activeStyle.now : .plain
        )
    }

    /// Done or not, and where it stands against the clock, for VoiceOver.
    private var accessibilityStatus: String {
        var parts = [task.isDone ? "Done" : "Not done"]
        if let markLabel { parts.append(markLabel) } else if mark == .late { parts.append("Late") }
        if let start = task.start { parts.append(TaskTime.range(start, start + task.duration)) }
        return parts.joined(separator: ", ")
    }

    private var markLabel: String? { TaskTime.label(mark) }

    /// Saves the new name; an empty one keeps the old.
    private func rename() {
        guard isEditing else { return }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty { store.rename(task.id, to: trimmed) }
        list.editingID = nil
    }

    private var check: some View {
        TaskCheck(isDone: task.isDone, isFocus: isFocus)
        // A finger-sized target around the tick; a tap on it ticks, a tap on the name edits.
        .contentShape(Rectangle().inset(by: -BernaSpacing.md))
        .onTapGesture { if !isEditing { tap(onTick: true) } }
        .accessibilityHidden(true)
    }
}

/// A task's tick circle.
struct TaskCheck: View {
    let isDone: Bool
    let isFocus: Bool

    @Environment(\.bernaTheme) private var theme

    var body: some View {
        ZStack {
            // In focus the tick has no colour: the orb is the only accent on screen.
            Circle().fill(isDone ? (isFocus ? BernaColor.fill : theme.accent) : .clear)
            Circle().strokeBorder(
                isDone ? (isFocus ? .clear : theme.accent) : BernaColor.textTertiary, lineWidth: 1.5
            )
            if isDone {
                Image(systemName: "checkmark")
                    .font(BernaFont.caption.weight(.bold))
                    .foregroundStyle(isFocus ? BernaColor.textTertiary : theme.onAccent)
                    .transition(BernaTransition.statusIcon)
            }
        }
        .frame(width: PhoneMetrics.check, height: PhoneMetrics.check)
        .frame(width: BernaSize.icon, height: BernaSize.icon)
    }
}

/// "Now" or "Next" and a task's start and end time, "10:00–10:45".
struct TaskTime: View {
    let start: Double
    let end: Double
    let mark: TimeMark?
    let isFocus: Bool
    /// On its own line under the name: a size smaller.
    var isSmall = false
    /// How "Now" is shown in focus: on the active row as its highlight style says.
    var now: NowStyle = .plain

    /// "Now" in focus: grey as the rest, in blue, or in blue on a blue pill.
    enum NowStyle { case plain, accent, pill }

    @Environment(\.bernaTheme) private var theme

    /// The pill shows only around "Now" in focus.
    private var isPill: Bool { isFocus && now == .pill && mark == .now }

    static func label(_ mark: TimeMark?) -> String? {
        switch mark {
        case .now: "Now"
        case .next: "Next"
        case .late, nil: nil
        }
    }

    static func range(_ start: Double, _ end: Double) -> String {
        "\(DayPlan.timeLabel(start))–\(DayPlan.timeLabel(end))"
    }

    var body: some View {
        HStack(spacing: BernaSpacing.xs) {
            if let label = Self.label(mark) {
                Text(label)
                    .font(isSmall || isPill ? BernaFont.footnoteStrong : BernaFont.subheadlineStrong)
                    .focusFade(isFocus, normal: markColor(inFocus: false), focus: markColor(inFocus: true))
                    // The pill: as the Hero 1 · Soft card's "Now" (Nace, 2026-12-22).
                    .padding(.horizontal, isPill ? BernaSpacing.sm : 0)
                    .padding(.vertical, isPill ? BernaSpacing.xxs : 0)
                    .background { Capsule().fill(WorktideColor.accentTint).opacity(isPill ? 1 : 0) }
            }
            Text(Self.range(start, end))
                .font(isSmall ? BernaFont.footnote : BernaFont.subheadline)
                .monospacedDigit()
                .focusFade(
                    isFocus,
                    normal: mark == .late ? markColor(inFocus: false) : BernaColor.textTertiary,
                    focus: mark == .late ? markColor(inFocus: true) : BernaColor.textTertiary
                )
        }
        .fixedSize()
    }

    /// The accent for "Now" and "Next", the warning colour for a late task; grey in focus,
    /// where the orb is the only colour on screen.
    private func markColor(inFocus: Bool) -> Color {
        if inFocus { return now == .plain ? BernaColor.textSecondary : theme.accentText }
        return mark == .late ? BernaColor.warning : theme.accentText
    }
}

/// What follows the finger while a task is dragged.
/// The lifted task: the row itself, floating over the list under the finger, as in Reminders.
struct TodayDragPreview: View {
    let title: String

    var body: some View {
        HStack(spacing: BernaSpacing.md) {
            Circle()
                .strokeBorder(BernaColor.textTertiary, lineWidth: 1.5)
                .frame(width: PhoneMetrics.check, height: PhoneMetrics.check)
                .frame(width: BernaSize.icon, height: BernaSize.icon)
            Text(title)
                .font(BernaFont.callout)
                .foregroundStyle(BernaColor.textPrimary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, BernaSpacing.lg)
        .frame(maxHeight: .infinity)
        .bernaFloating(in: RoundedRectangle(cornerRadius: BernaRadius.lg, style: .continuous))
    }
}
