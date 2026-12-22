import BernaDesignSystem
import SwiftUI

/// The accent line that shows where a dragged task will be inserted.
struct DropLine: View {
    @Environment(\.bernaTheme) private var theme

    var body: some View {
        Capsule()
            .fill(theme.accent)
            .frame(height: BernaSpacing.xxs)
    }
}

/// A name edited in place. Enter, or clicking elsewhere, keeps the new name; Esc, or an emptied
/// field, keeps the old one.
struct NameField: View {
    let name: String
    let placeholder: String
    let font: Font
    let onCommit: (String) -> Void
    let onEnd: () -> Void

    @State private var draft = ""
    @State private var isDone = false
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(placeholder, text: $draft)
            .textFieldStyle(.plain)
            .font(font)
            .foregroundStyle(BernaColor.textPrimary)
            .focused($isFocused)
            .onSubmit { end(keeping: true) }
            .onExitCommand { end(keeping: false) }
            .onChange(of: isFocused) { _, focused in
                if !focused { end(keeping: true) }
            }
            .onAppear {
                draft = name
                isFocused = true
            }
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func end(keeping: Bool) {
        guard !isDone else { return }
        isDone = true
        let trimmed = draft.trimmingCharacters(in: .whitespaces)
        if keeping, !trimmed.isEmpty, trimmed != name { onCommit(trimmed) }
        onEnd()
    }
}

struct TaskRow: View {
    let task: PlanTask

    @EnvironmentObject private var store: DayStore
    @State private var isHovered = false
    /// A dragged task is over this row and would be inserted above it.
    @State private var isDropTarget = false

    private var isEditing: Bool { store.editingTaskID == task.id }
    private var isSelected: Bool { store.selectedTaskID == task.id }

    var body: some View {
        HStack(spacing: BernaSpacing.sm) {
            Image(systemName: "line.3.horizontal")
                .font(BernaFont.caption.weight(.medium))
                .foregroundStyle(isHovered ? BernaColor.textTertiary : BernaColor.iconSubtle)
                // In focus a task is only ticked: no grip.
                .opacity(store.isFocusing ? 0 : 1)
                .pointerStyle(.grabIdle)
                .help("Drag to reorder, or onto the schedule")
                .accessibilityHidden(true)

            TaskCheck(title: task.title, isDone: task.isDone) {
                // A ticked task stays a moment, struck through, before it leaves (as on the phone).
                if !task.isDone { store.leavingTaskIDs.insert(task.id) }
                withAnimation(BernaMotion.standard) { store.toggleDone(task.id) }
                Task {
                    try? await Task.sleep(for: .seconds(BernaMotion.interstitialHold))
                    withAnimation(BernaMotion.standard) { _ = store.leavingTaskIDs.remove(task.id) }
                }
            }

            if isEditing {
                NameField(name: task.title, placeholder: "Task name", font: BernaFont.footnote) {
                    store.rename(task.id, to: $0)
                } onEnd: {
                    store.editingTaskID = nil
                }
            } else {
                Text(task.title)
                    .font(BernaFont.footnote)
                    .strikethrough(task.isDone)
                    .focusFade(
                        store.isFocusing,
                        normal: task.isDone ? BernaColor.textTertiary : BernaColor.textPrimary,
                        focus: task.isDone ? BernaColor.textTertiary : BernaColor.textSecondary
                    )
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { if !store.isFocusing { store.editingTaskID = task.id } }
                    .help("Double-click to rename")
            }

            // Start and end, as on the phone; "Now" in front while it is on (Nace, 2026-12-22).
            if let start = task.start {
                TimelineView(.everyMinute) { context in
                    TimeSlotLabel(text: timeText(start, at: context.date))
                        .fixedSize()
                        .background(BernaColor.fill, in: Capsule())
                }
            }
        }
        .padding(.leading, WorktideMetrics.rowPadding)
        // The time label keeps the same gap to the row's end as to its top and bottom.
        .padding(.trailing, WorktideMetrics.timeSlotInset)
        .frame(minHeight: WorktideMetrics.row)
        .background(isSelected ? WorktideColor.accentTint : .clear, in: shape)
        .background(BernaColor.fill.opacity(isHovered || isEditing ? 1 : 0), in: shape)
        .overlay(alignment: .top) { if isDropTarget { DropLine() } }
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .animation(BernaMotion.fast, value: isHovered)
        .animation(BernaMotion.fast, value: isSelected)
        .animation(BernaMotion.fast, value: isDropTarget)
        .taskActions(task)
        .onDrop(of: [.text], isTargeted: $isDropTarget) { providers in
            guard !store.isFocusing else { return false }
            return providers.loadTaskID { id in
                store.draggedTaskID = nil
                guard id != task.id, store.task(id) != nil, !store.isFocusing else { return }
                withAnimation(BernaMotion.standard) { store.moveTask(id, before: task.id) }
            }
        }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: WorktideMetrics.rowRadius, style: .continuous)
    }

    /// "10:00–10:45", or "Now 10:00–10:45" while an open task is on the schedule today.
    private func timeText(_ start: Double, at date: Date) -> String {
        let range = DayPlan.timeRange(start, start + task.duration)
        guard store.isToday, !task.isDone else { return range }
        let hour = DayStore.markTime(date).timeIntervalSince(store.day) / 3600
        return start <= hour && hour < start + task.duration ? "Now \(range)" : range
    }
}

/// The start and end time at the end of a scheduled task's row.
private struct TimeSlotLabel: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "calendar")
            .font(BernaFont.caption)
            .monospacedDigit()
            .foregroundStyle(BernaColor.textSecondary)
            .padding(.horizontal, BernaSpacing.sm)
            .frame(minWidth: WorktideMetrics.timeSlotWidth, minHeight: WorktideMetrics.timeSlotHeight)
    }
}
