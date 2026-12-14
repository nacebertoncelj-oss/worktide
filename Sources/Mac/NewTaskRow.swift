import BernaDesignSystem
import SwiftUI

// MARK: - Adding in place

/// "Add task" as a row of the list: its "+" stands under the tasks' circles and its label under
/// their names, and the whole row lights up under the pointer like a task.
struct AddTaskButton: View {
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: BernaSpacing.sm) {
                // The columns of a task row.
                Image(systemName: "line.3.horizontal")
                    .font(BernaFont.caption.weight(.medium))
                    .hidden()
                Image(systemName: "plus")
                    .font(BernaFont.caption.weight(.medium))
                    .frame(width: BernaSize.icon, height: BernaSize.icon)
                    .accessibilityHidden(true)
                Text("Add task")
                    .font(BernaFont.footnoteStrong)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            // Quiet, so the tasks have the attention (Nace, 2026-12-08, as on the phone), but not
            // so faint it looks disabled (Nace, 2026-12-11).
            .foregroundStyle(BernaColor.textTertiary)
            .padding(.horizontal, WorktideMetrics.rowPadding)
            .frame(minHeight: WorktideMetrics.row)
            .contentShape(Rectangle())
            .background(
                BernaColor.fill.opacity(isHovered ? 1 : 0),
                in: RoundedRectangle(cornerRadius: WorktideMetrics.rowRadius, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(BernaMotion.fast, value: isHovered)
        .bernaClickPointer()
    }
}

/// The field "Add task" turns into: Enter adds the task and stays for the next one, the "x" or
/// Esc turns it back into the button.
struct NewTaskRow: View {
    let project: Project?

    @EnvironmentObject private var store: DayStore
    @State private var title = ""
    @FocusState private var isFocused: Bool
    @State private var isHovered = false
    @State private var clickMonitor: Any?

    var body: some View {
        HStack(spacing: BernaSpacing.sm) {
            // The columns of a task row, so the circle stands under the other circles.
            Image(systemName: "line.3.horizontal")
                .font(BernaFont.caption.weight(.medium))
                .hidden()
            Circle()
                .strokeBorder(BernaColor.iconSubtle, lineWidth: 1.5)
                .frame(width: WorktideMetrics.check, height: WorktideMetrics.check)
                .frame(width: BernaSize.icon, height: BernaSize.icon)

            TextField("Task name, then Enter", text: $title)
                .textFieldStyle(.plain)
                .font(BernaFont.footnote)
                .foregroundStyle(BernaColor.textPrimary)
                .focused($isFocused)
                .onSubmit(add)
                .onExitCommand(perform: close)
                .accessibilityLabel(project.map { "New task in \($0.name)" } ?? "New task")

            BernaIconButton(
                systemImage: "xmark", label: "Cancel", variant: .plain,
                size: BernaSize.controlCompact, action: close
            )
            .help("Cancel (Esc)")
        }
        .padding(.horizontal, WorktideMetrics.rowPadding)
        .frame(minHeight: WorktideMetrics.row)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .onAppear {
            isFocused = true
            // A click anywhere outside this row keeps what was typed and closes the field.
            clickMonitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { event in
                if !isHovered {
                    add()
                    close()
                }
                return event
            }
        }
        .onDisappear {
            if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        }
        // Focus started (here or on the phone): what was typed is kept, and the field closes.
        .onChange(of: store.isFocusing) { _, isFocusing in
            guard isFocusing else { return }
            add()
            close()
        }
    }

    private func add() {
        let name = title.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        withAnimation(BernaMotion.standard) { store.addTask(name, to: project?.id) }
        title = ""
        isFocused = true
    }

    private func close() {
        withAnimation(BernaMotion.standard) { store.adding = nil }
    }
}
