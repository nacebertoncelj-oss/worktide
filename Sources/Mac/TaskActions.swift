import BernaDesignSystem
import SwiftUI

extension View {
    /// What a task row and its schedule box share: the right-click menu, and dragging onto the schedule.
    func taskActions(_ task: PlanTask) -> some View {
        modifier(TaskActions(task: task))
    }
}

extension [NSItemProvider] {
    /// The task a drop carries, read from the drop itself: text dragged in from another app, or
    /// a drag that ended somewhere else earlier, moves nothing (QA 2026-12-08). `false` when the
    /// drop holds no text at all.
    func loadTaskID(_ handler: @escaping @MainActor (UUID) -> Void) -> Bool {
        guard let provider = first(where: { $0.canLoadObject(ofClass: NSString.self) }) else { return false }
        _ = provider.loadObject(ofClass: NSString.self) { object, _ in
            guard let text = object as? NSString, let id = UUID(uuidString: text as String) else { return }
            Task { @MainActor in handler(id) }
        }
        return true
    }
}

private struct TaskActions: ViewModifier {
    let task: PlanTask

    @EnvironmentObject private var store: DayStore

    func body(content: Content) -> some View {
        content
            .onDrag {
                store.draggedTaskID = task.id
                return NSItemProvider(object: task.id.uuidString as NSString)
            } preview: {
                Text(task.title)
                    .font(BernaFont.footnoteStrong)
                    .foregroundStyle(BernaColor.textPrimary)
                    .lineLimit(1)
                    .padding(.horizontal, BernaSpacing.md)
                    .padding(.vertical, BernaSpacing.sm)
                    .background(BernaColor.surface, in: Capsule())
                    .overlay { Capsule().strokeBorder(BernaColor.border, lineWidth: 1) }
            }
            // A click selects the task, for the keyboard and the Task menu.
            .simultaneousGesture(TapGesture().onEnded { store.selectedTaskID = task.id })
            // In focus a task is only ticked (as on the phone): no menu.
            .bernaContextMenu(onOpen: { store.selectedTaskID = task.id }) {
                guard !store.isFocusing else { return [] }
                var entries: [BernaMenuEntry] = [
                    .button(task.isDone ? "Mark as Not Done" : "Mark as Done") { store.toggleDone(task.id) },
                ]
                if task.start == nil {
                    entries.append(.button("Add to Schedule") { store.scheduleInNextFreeSlot(task.id) })
                } else {
                    entries.append(.button("Remove from Schedule") { store.unschedule(task.id) })
                }
                entries += [
                    .button("Rename") { store.editingTaskID = task.id },
                    .divider,
                    .button("Move to Next Day") { store.moveTaskToNextDay(task.id) },
                ]
                if !store.isToday {
                    entries.append(.button("Move to Today") { store.moveTaskToToday(task.id) })
                }
                entries += [.divider, .button("Delete Task", destructive: true) { store.deleteTask(task.id) }]
                return entries
            }
    }
}
