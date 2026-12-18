import BernaDesignSystem
import SwiftUI
import UniformTypeIdentifiers

/// The day as a timeline: every scheduled task has its own box, as tall as it takes. Tasks that
/// share time stand side by side. A task dragged here (from the list, or a box already here)
/// shows where it will land, on the half hour.
struct ScheduleColumn: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The card scrolls in its own box under the heading.
    let scrolls: Bool
    @EnvironmentObject private var store: DayStore
    /// Observed so the hours follow Settings at once.
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.bernaTheme) private var theme
    /// Where the dragged task would start if dropped now.
    @State private var dropStart: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: BernaSpacing.sm) {
            HStack {
                Text("Schedule")
                    .font(BernaFont.footnoteStrong)
                    .foregroundStyle(BernaColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if store.isLoading {
                    BernaSkeleton(width: WorktideMetrics.timeSlotWidth)
                } else {
                    Text("\(store.scheduled.count) of \(store.dayTasks.count) tasks scheduled")
                        .font(BernaFont.caption)
                        .monospacedDigit()
                        .foregroundStyle(BernaColor.textTertiary)
                        .contentTransition(.numericText())
                        .animation(BernaMotion.standard, value: store.scheduled.count)
                        .animation(BernaMotion.standard, value: store.dayTasks.count)
                }
            }
            // As tall as the Tasks heading with its button, so the two cards start level.
            .frame(minHeight: BernaSize.controlCompact)
            .padding(.horizontal, BernaSpacing.xs)

            ColumnScroll(isOn: scrolls) {
                // In focus the schedule stays, quieter, and is not edited (Nace, 2026-12-08); it
                // steps back after the first task card, in the sequence.
                BernaCard {
                    TimelineView(.everyMinute) { context in
                        timeline(
                            hours: store.hours,
                            now: store.isToday ? DayStore.markTime(context.date).timeIntervalSince(store.day) / 3600 : nil
                        )
                    }
                }
                .bernaSurface(store.isFocusing ? .outline : .glass)
                .animation(FocusSequence.card(1, isFocusing: store.isFocusing, reduceMotion: reduceMotion), value: store.isFocusing)
            }
        }
    }

    private func timeline(hours: DayHours, now: Double?) -> some View {
        let y = { (hour: Double) in CGFloat(hour - hours.first) * WorktideMetrics.hour }
        let columns = DayPlan.columns(for: store.scheduled)

        return ZStack(alignment: .topLeading) {
            ForEach(Array(stride(from: hours.first, through: hours.last, by: 1)), id: \.self) { hour in
                BernaDivider()
                    .offset(y: y(hour))
                Text(DayPlan.timeLabel(hour))
                    .font(BernaFont.caption)
                    .monospacedDigit()
                    .foregroundStyle(BernaColor.textTertiary)
                    .offset(y: y(hour) + BernaSpacing.xs)
            }

            if store.isLoading {
                // Two boxes where tasks might be, while the plan is still coming from iCloud.
                ForEach([1.0, 3.5], id: \.self) { hour in
                    BernaSkeleton(.block(radius: BernaRadius.sm), height: WorktideMetrics.hour - BernaSpacing.xs)
                        .padding(.leading, WorktideMetrics.hourGutter)
                        .offset(y: y(hours.first + hour) + BernaSpacing.xxs)
                }
                .transition(BernaTransition.fade)
            } else if store.scheduled.isEmpty, dropStart == nil {
                Text("Nothing scheduled yet. Drag a task here.")
                    .font(BernaFont.caption)
                    .foregroundStyle(BernaColor.textTertiary)
                    .padding(.leading, WorktideMetrics.hourGutter)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .transition(BernaTransition.fade)
            }

            // Boxes need the timeline's width to share it when tasks overlap.
            GeometryReader { geometry in
                let room = geometry.size.width - WorktideMetrics.hourGutter
                ForEach(store.scheduled) { task in
                    if let start = task.start, let end = task.end {
                        let slot = columns[task.id] ?? DayPlan.Column(column: 0, count: 1)
                        let gaps = WorktideMetrics.overlapGap * CGFloat(slot.count - 1)
                        let width = max(0, (room - gaps) / CGFloat(slot.count))
                        ScheduleBox(task: task, isNow: now.map { start <= $0 && $0 < end } ?? false)
                            .frame(width: width, height: boxHeight(task.duration))
                            .offset(
                                x: WorktideMetrics.hourGutter + CGFloat(slot.column) * (width + WorktideMetrics.overlapGap),
                                y: y(start) + BernaSpacing.xxs
                            )
                            .transition(BernaTransition.pop)
                    }
                }
            }

            if let dropStart, let task = store.task(store.draggedTaskID) {
                DropGhost(label: "\(DayPlan.timeLabel(dropStart))–\(DayPlan.timeLabel(dropStart + task.duration))")
                    .frame(height: boxHeight(task.duration))
                    .padding(.leading, WorktideMetrics.hourGutter)
                    .offset(y: y(dropStart) + BernaSpacing.xxs)
                    .animation(BernaMotion.fast, value: dropStart)
                    .transition(BernaTransition.fade)
                    .allowsHitTesting(false)
            }

            if let now, now >= hours.first, now <= hours.last {
                HStack(spacing: 0) {
                    // In focus the line has no colour: the orb is the only accent on screen.
                    Circle()
                        .fill(store.isFocusing ? BernaColor.textTertiary : theme.accent)
                        .frame(width: BernaSpacing.sm, height: BernaSpacing.sm)
                    Rectangle()
                        .fill(store.isFocusing ? BernaColor.textTertiary : theme.accent)
                        .frame(height: 1.5)
                }
                .padding(.leading, WorktideMetrics.hourGutter - BernaSpacing.sm)
                .offset(y: y(now) - BernaSpacing.xs)
                .allowsHitTesting(false)
                .accessibilityLabel("Now, \(DayPlan.timeLabel(now))")
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: y(hours.last) + BernaSpacing.xl, alignment: .topLeading)
        .contentShape(Rectangle())
        .onDrop(of: [.text], delegate: ScheduleDrop(store: store, dropStart: $dropStart))
        .animation(BernaMotion.standard, value: hours)
    }

    private func boxHeight(_ duration: Double) -> CGFloat {
        CGFloat(duration) * WorktideMetrics.hour - BernaSpacing.xs
    }
}

/// Follows a task dragged over the schedule and places it on drop. The task is centred on the
/// pointer, so it lands where it is held.
private struct ScheduleDrop: DropDelegate {
    let store: DayStore
    @Binding var dropStart: Double?

    func validateDrop(info: DropInfo) -> Bool {
        // In focus the schedule is not edited.
        store.draggedTaskID != nil && !store.isFocusing
    }

    func dropEntered(info: DropInfo) {
        dropStart = start(at: info)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        dropStart = start(at: info)
        return DropProposal(operation: .move)
    }

    func dropExited(info: DropInfo) {
        withAnimation(BernaMotion.fast) { dropStart = nil }
    }

    func performDrop(info: DropInfo) -> Bool {
        let start = start(at: info)
        dropStart = nil
        guard !store.isFocusing else { return false }
        return info.itemProviders(for: [.text]).loadTaskID { [store] id in
            store.draggedTaskID = nil
            guard store.task(id) != nil, !store.isFocusing else { return }
            withAnimation(BernaMotion.standard) { store.schedule(id, atHour: start) }
        }
    }

    private func start(at info: DropInfo) -> Double {
        let hours = store.hours
        let duration = store.task(store.draggedTaskID)?.duration ?? 1
        let pointer = hours.first + Double(info.location.y / WorktideMetrics.hour)
        return DayPlan.snappedStart(pointer - duration / 2, duration: duration, in: hours)
    }
}

/// The outline of where a dragged task will land.
private struct DropGhost: View {
    let label: String

    @Environment(\.bernaTheme) private var theme

    var body: some View {
        Text(label)
            .font(BernaFont.caption)
            .monospacedDigit()
            .foregroundStyle(theme.accentText)
            .padding(.horizontal, BernaSpacing.sm)
            .padding(.vertical, BernaSpacing.xxs)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(WorktideColor.accentTint, in: shape)
            .overlay { shape.strokeBorder(theme.accent, style: StrokeStyle(lineWidth: 1, dash: [4, 3])) }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: BernaRadius.sm, style: .continuous)
    }
}

private struct ScheduleBox: View {
    let task: PlanTask
    let isNow: Bool

    @EnvironmentObject private var store: DayStore
    @Environment(\.bernaTheme) private var theme
    @State private var isHovered = false
    /// The edge being dragged, and everything as it was when that drag began.
    @State private var resizing: Edge?
    @State private var contentAtDragStart: DayStore.Content?

    private var isSelected: Bool { store.selectedTaskID == task.id }

    var body: some View {
        HStack(alignment: .top, spacing: BernaSpacing.xs) {
            TaskCheck(
                title: task.title, isDone: task.isDone,
                size: WorktideMetrics.checkSmall, hitSize: WorktideMetrics.timeSlotHeight
            ) { withAnimation(BernaMotion.standard) { store.toggleDone(task.id) } }

            // Title and details share a line when they fit, as in the design.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: BernaSpacing.sm) { title; meta }
                VStack(alignment: .leading, spacing: 0) { title; meta }
            }
        }
        // Room above the text for the grip on the top edge (Nace, 2026-11-17); a half-hour box,
        // the shortest, still holds the tick's whole line.
        .padding(.horizontal, BernaSpacing.md)
        .padding(.top, BernaSpacing.sm)
        .padding(.bottom, BernaSpacing.xxs)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background((isNow || isSelected) && !store.isFocusing ? WorktideColor.accentTint : BernaColor.fill, in: shape)
        .background(BernaColor.fill.opacity(isHovered ? 1 : 0), in: shape)
        .overlay { shape.strokeBorder(isNow ? (store.isFocusing ? BernaColor.textTertiary : theme.accent) : .clear, lineWidth: 1) }
        .clipShape(shape)
        .contentShape(shape)
        .pointerStyle(.grabIdle)
        .help(task.title)
        .taskActions(task)
        // Above the draggable box, so pulling an edge resizes it instead of moving it.
        .overlay(alignment: .top) { edgeHandle(.top) }
        .overlay(alignment: .bottom) { edgeHandle(.bottom) }
        .onHover { isHovered = $0 }
        .animation(BernaMotion.fast, value: isHovered)
        .animation(BernaMotion.fast, value: isSelected)
    }

    private enum Edge { case top, bottom }

    /// A grip on the box's top or bottom edge, shown under the pointer. Dragging the top one
    /// changes when the task starts, the bottom one when it ends, on the half hour.
    private func edgeHandle(_ edge: Edge) -> some View {
        Capsule()
            // The strongest tone there is, so the grip stands out on the box's fill in light and dark.
            .fill(resizing == edge ? theme.accent : BernaColor.textPrimary)
            .frame(width: BernaSpacing.xxl, height: BernaSpacing.xs)
            .opacity((isHovered || resizing != nil) && !store.isFocusing ? 1 : 0)
            // In focus the schedule is not edited.
            .allowsHitTesting(!store.isFocusing)
            .frame(maxWidth: .infinity, minHeight: BernaSpacing.sm)
            .contentShape(Rectangle())
            .pointerStyle(.rowResize)
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { drag in
                        let before = contentAtDragStart ?? store.content
                        contentAtDragStart = before
                        resizing = edge
                        guard let from = before[task.id], let fromStart = from.start else { return }
                        let delta = Double(drag.translation.height / WorktideMetrics.hour)
                        var start = fromStart, duration = from.duration
                        switch edge {
                        case .top:
                            (start, duration) = DayPlan.movingStart(of: fromStart, duration: from.duration, by: delta, in: store.hours)
                        case .bottom:
                            duration = DayPlan.movingEnd(of: fromStart, duration: from.duration, by: delta, in: store.hours)
                        }
                        guard start != task.start || duration != task.duration else { return }
                        withAnimation(BernaMotion.fast) { store.resize(task.id, start: start, duration: duration) }
                    }
                    .onEnded { _ in
                        if let before = contentAtDragStart { store.finishResizing(from: before) }
                        contentAtDragStart = nil
                        resizing = nil
                    }
            )
            .help(edge == .top ? "Drag to change the start" : "Drag to change the end")
            .accessibilityHidden(true)
    }

    private var title: some View {
        Text(task.title)
            .font(BernaFont.footnoteStrong)
            .strikethrough(task.isDone)
            .foregroundStyle(task.isDone ? BernaColor.textSecondary : BernaColor.textPrimary)
            .lineLimit(1)
    }

    private var meta: some View {
        let time = "\(DayPlan.timeLabel(task.start ?? 0))–\(DayPlan.timeLabel(task.end ?? 0))"
        return Text(store.projectName(of: task).map { "\($0) · \(time)" } ?? time)
            .font(BernaFont.caption)
            .monospacedDigit()
            .foregroundStyle(BernaColor.textSecondary)
            .lineLimit(1)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: BernaRadius.sm, style: .continuous)
    }
}
