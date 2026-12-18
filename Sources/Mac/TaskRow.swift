import BernaDesignSystem
import SwiftUI

struct TaskRow: View {
    let task: PlanTask

    @EnvironmentObject private var store: DayStore
    @Environment(\.bernaTheme) private var theme
    @State private var isHovered = false
    /// A dragged task is over this row and would be inserted above it.
    @State private var isDropTarget = false

    private var isEditing: Bool { store.editingTaskID == task.id }
    private var isSelected: Bool { store.selectedTaskID == task.id }

    var body: some View {
        HStack(spacing: BernaSpacing.sm) {
            BernaDragGrip(isHighlighted: isHovered)
                // In focus a task is only ticked: no grip.
                .opacity(store.isFocusing ? 0 : 1)
                .help("Drag to reorder, or onto the schedule")

            BernaTickButton(task.title, isOn: task.isDone, isMuted: store.isFocusing) {
                // A ticked task stays a moment, struck through, before it leaves (as on the phone).
                if !task.isDone { store.leavingTaskIDs.insert(task.id) }
                withAnimation(BernaMotion.standard) { store.toggleDone(task.id) }
                Task {
                    try? await Task.sleep(for: .seconds(BernaMotion.interstitialHold))
                    withAnimation(BernaMotion.standard) { _ = store.leavingTaskIDs.remove(task.id) }
                }
            }

            if isEditing {
                BernaRenameField(task.title, placeholder: "Task name", font: BernaFont.footnote) {
                    store.rename(task.id, to: $0)
                } onEnd: {
                    store.editingTaskID = nil
                }
            } else {
                Text(task.title)
                    .font(BernaFont.footnote)
                    .strikethrough(task.isDone)
                    .bernaColorFade(
                        store.isFocusing,
                        normal: task.isDone ? BernaColor.textTertiary : BernaColor.textPrimary,
                        muted: task.isDone ? BernaColor.textTertiary : BernaColor.textSecondary
                    )
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { if !store.isFocusing { store.editingTaskID = task.id } }
                    .help("Double-click to rename")
            }

            if let start = task.start {
                BernaTimeChip("Start \(DayPlan.timeLabel(start))")
            }
        }
        .padding(.leading, WorktideMetrics.rowPadding)
        // The time label keeps the same gap to the row's end as to its top and bottom.
        .padding(.trailing, WorktideMetrics.timeSlotInset)
        .frame(minHeight: WorktideMetrics.row)
        .background(isSelected ? theme.accentTint : .clear, in: shape)
        .background(BernaColor.fill.opacity(isHovered || isEditing ? 1 : 0), in: shape)
        .overlay(alignment: .top) { if isDropTarget { BernaDropLine() } }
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
}
