import BernaDesignSystem
import SwiftUI

/// One card of tasks: a project's, or with no project "Others", the tasks that stand on their own;
/// each with its name and menu on top.
struct TaskListCard: View {
    let project: Project?

    @EnvironmentObject private var store: DayStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isConfirmingDelete = false
    /// A dragged task is over the end of this card's list.
    @State private var isDropTarget = false

    var body: some View {
        let tasks = store.tasks(in: project?.id)
        // Rows reach closer to the card's edge than its text, so their hover highlight has room.
        // In focus only the card's outline (as on the phone).
        BernaCard(padding: WorktideMetrics.rowInset) {
            VStack(alignment: .leading, spacing: 0) {
                ProjectHeader(project: project, isConfirmingDelete: $isConfirmingDelete)

                // A ticked task leaves the list after a moment (as on the phone); the orb keeps count of it.
                ForEach(tasks.filter { !$0.isDone || store.leavingTaskIDs.contains($0.id) }) { task in
                    TaskRow(task: task)
                        .transition(BernaTransition.fade)
                }

                // The end of the list: where new tasks go, and where a dropped task becomes the last.
                // Not in focus: the list is then only ticked off.
                // A field still being typed in stays until it has kept what was typed.
                if !store.isFocusing || store.adding == .task(project?.id) {
                VStack(alignment: .leading, spacing: 0) {
                    // Only under tasks: an empty list starts straight with "Add task".
                    if tasks.contains(where: { !$0.isDone }) {
                        BernaDivider()
                            .overlay { if isDropTarget { BernaDropLine() } }
                            .padding(.horizontal, WorktideMetrics.rowPadding)
                            .padding(.vertical, BernaSpacing.xs)
                    }
                    if store.adding == .task(project?.id) {
                        NewTaskRow(project: project)
                            .transition(BernaTransition.fade)
                    } else {
                        AddTaskButton {
                            withAnimation(BernaMotion.standard) { store.adding = .task(project?.id) }
                        }
                        .transition(BernaTransition.fade)
                    }
                }
                .contentShape(Rectangle())
                .transition(.opacity.animation(BernaModeSequence.controls(isEntering: store.isFocusing, reduceMotion: reduceMotion)))
                .onDrop(of: [.text], isTargeted: $isDropTarget) { providers in
                    guard !store.isFocusing else { return false }
                    return providers.loadTaskID { id in
                        store.draggedTaskID = nil
                        guard store.task(id) != nil, !store.isFocusing else { return }
                        withAnimation(BernaMotion.standard) { store.moveTask(id, toEndOf: project?.id) }
                    }
                }
                }
            }
        }
        .bernaSurface(store.isFocusing ? .outline : .glass)
        .animation(BernaMotion.fast, value: isDropTarget)
        .confirmationDialog(
            "Delete “\(project?.name ?? "")” and its \(store.taskCount(in: project?.id)) tasks?",
            isPresented: $isConfirmingDelete
        ) {
            Button("Delete Project", role: .destructive) {
                guard let project else { return }
                withAnimation(BernaMotion.standard) { store.deleteProject(project.id) }
            }
        } message: {
            Text("Tasks on other days are deleted too. You can undo this with ⌘Z.")
        }
    }
}
