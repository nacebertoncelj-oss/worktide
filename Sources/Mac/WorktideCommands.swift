import BernaDesignSystem
import SwiftUI

/// The menu bar: everything the window does with the pointer also has a menu item and a key.
/// The Task menu acts on the selected task (click a task, or use ↑ and ↓).
struct WorktideCommands: Commands {
    @ObservedObject var store: DayStore

    private var selected: PlanTask? { store.task(store.selectedTaskID) }
    /// While a name is being typed, plain keys belong to the text field.
    private var isTyping: Bool {
        store.editingTaskID != nil || store.editingProjectID != nil || store.adding != nil
    }
    /// In focus the list is only ticked off (as on the phone): nothing is added or edited.
    private var isFocusing: Bool { store.isFocusing }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Task") { animate { store.beginAddingTask() } }
                .keyboardShortcut("n")
                .disabled(isFocusing)
            Button("New Project") { animate { store.adding = .project } }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(isFocusing)
        }

        CommandMenu("Task") {
            Button(selected?.isDone == true ? "Mark as Not Done" : "Mark as Done") {
                act { store.toggleDone($0.id) }
            }
            .keyboardShortcut(.return, modifiers: .command)

            Button("Rename") { act { store.editingTaskID = $0.id } }
                .keyboardShortcut(.return, modifiers: [])
                .disabled(isTyping || isFocusing)

            Button(selected?.start == nil ? "Add to Schedule" : "Remove from Schedule") {
                act { $0.start == nil ? store.scheduleInNextFreeSlot($0.id) : store.unschedule($0.id) }
            }
            .keyboardShortcut("e")
            .disabled(isFocusing)

            Button("Move to Next Day") { act { store.moveTaskToNextDay($0.id) } }
                .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
                .disabled(isFocusing)

            Divider()

            Button("Delete") { act { store.deleteTask($0.id) } }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(isFocusing)

            Divider()

            Button("Select Next Task") { store.moveSelection(by: 1) }
                .keyboardShortcut(.downArrow, modifiers: [])
                .disabled(isTyping)
            Button("Select Previous Task") { store.moveSelection(by: -1) }
                .keyboardShortcut(.upArrow, modifiers: [])
                .disabled(isTyping)
        }
    }

    /// Runs `action` on the selected task; does nothing without one.
    private func act(_ action: (PlanTask) -> Void) {
        guard let selected else { return }
        animate { action(selected) }
    }

    private func animate(_ action: () -> Void) {
        withAnimation(BernaMotion.standard, action)
    }
}
