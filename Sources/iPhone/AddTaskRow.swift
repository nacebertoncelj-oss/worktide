import BernaDesignSystem
import SwiftUI

/// The "+" at the bottom right: a new task on its own, at the top of the list without a heading,
/// or a new project (Nace, 2026-12-08). A project's tasks come from the row at its end.
struct AddTaskButton: View {
    @EnvironmentObject private var list: TodayList

    var body: some View {
        Menu {
            // Text only: the icons sat on the white glass with too little contrast (Nace, 2026-12-10).
            Button("New Task") {
                withAnimation(phoneMotion(BernaMotion.standard)) { list.adding = TaskGroup(projectID: nil) }
            }
            Button("New Project") {
                list.projectName = ""
                list.naming = (nil, true)
            }
        } label: {
            Image(systemName: "plus")
                .font(BernaFont.headline)
                .foregroundStyle(BernaColor.textPrimary)
                .frame(width: BernaSize.controlMedium, height: BernaSize.controlMedium)
                .bernaFloating(in: Circle(), interactive: true)
        }
        .accessibilityLabel("Add")
    }
}

/// The last row of a group while its heading's "+" is open: a field for a new task. Return adds
/// the task and stays for the next one; the tick at the top of the screen adds it and closes the keyboard; the "x" in
/// the row cancels. Not shown in focus: the list is then only ticked off.
struct AddTaskRow: View {
    /// Where the new tasks go.
    let group: TaskGroup

    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var list: TodayList
    @Environment(\.bernaTheme) private var theme
    @State private var title = ""
    @FocusState private var isFocused: Bool

    private var isAdding: Bool { list.adding == group }

    var body: some View {
        Button {
            list.adding = group
            isFocused = true
        } label: {
            HStack(spacing: BernaSpacing.md) {
                if isAdding {
                    // The new task's tick, as on the Mac: what is typed is already a task.
                    Circle()
                        .strokeBorder(
                            BernaColor.textTertiary, lineWidth: 1.5
                        )
                        .frame(
                            width: PhoneMetrics.check,
                            height: PhoneMetrics.check
                        )
                        .frame(width: BernaSize.icon, height: BernaSize.icon)
                        .accessibilityHidden(true)
                } else {
                    Image(systemName: "plus")
                        .font(BernaFont.subheadline.weight(.medium))
                        .frame(width: BernaSize.icon, height: BernaSize.icon)
                        .accessibilityHidden(true)
                }

                if isAdding {
                    // A field that can grow keeps the keyboard on Return (a one-line field
                    // gives it up, and the list dipped under the keyboard and back). Return
                    // arrives as a line break, which `add` takes as "this task is done".
                    TextField("Task name", text: $title, axis: .vertical)
                        .font(BernaFont.body)
                        .foregroundStyle(BernaColor.textPrimary)
                        .tint(theme.accent)
                        .submitLabel(.return)
                        .focused($isFocused)
                        .onChange(of: title) { _, typed in
                            if typed.contains("\n") { add() }
                        }
                        .onChange(of: isFocused) { _, focused in
                            if !focused { close() }
                        }
                        // Opened from a project's "+": the field takes the keyboard at once.
                        .onAppear { isFocused = true }

                    BernaIconButton(
                        systemImage: "xmark", label: "Cancel", variant: .plain, size: BernaSize.controlSmall
                    ) {
                        // Drops what was typed.
                        title = ""
                        close()
                    }
                } else {
                    Text("Add task")
                        .font(BernaFont.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            // Quiet, so the tasks have the attention: the row ends every project (Nace, 2026-12-08).
            .foregroundStyle(isAdding ? theme.accentText : BernaColor.iconSubtle)
            .padding(.horizontal, BernaSpacing.lg)
            .frame(minHeight: BernaSize.rowMinHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isAdding ? "" : store.projects.first { $0.id == group.projectID }.map { "Add task to \($0.name)" } ?? "Add task")
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(TodayList.space)) } action: {
            list.frames[.end(group)] = $0
        }
        .onDisappear { list.frames[.end(group)] = nil }
        // What the list scrolls to while typing: the row with the gap it keeps above the keyboard.
        .padding(.bottom, PhoneMetrics.typingGap)
        .id(Slot.end(group))
        .padding(.bottom, -PhoneMetrics.typingGap)
        .containerValue(\.bernaDividerInset, PhoneMetrics.textInset)
    }

    /// What was typed, on one line: a pasted line break would stay inside the name.
    private var typed: String {
        title.split(whereSeparator: \.isNewline).joined(separator: " ").trimmingCharacters(in: .whitespaces)
    }

    /// Return: adds the task and keeps the keyboard for the next one. Nothing typed: closes.
    private func add() {
        let trimmed = typed
        guard !trimmed.isEmpty else {
            title = ""
            return close()
        }
        let clearsExamples = store.content.hasExamples
        withAnimation(phoneMotion(BernaMotion.standard)) {
            store.addTask(trimmed, to: group.projectID)
            // The first own task cleared the examples, an example project with them: the next
            // tasks go on their own too, under the first.
            if clearsExamples { list.adding = TaskGroup(projectID: nil) }
        }
        title = ""
    }

    /// Adds what was typed, if anything, and closes the field and the keyboard. Runs when the
    /// field loses the keyboard: the tick at the top, or scrolling the list.
    private func close() {
        let trimmed = typed
        if !trimmed.isEmpty {
            withAnimation(phoneMotion(BernaMotion.standard)) { store.addTask(trimmed, to: group.projectID) }
        }
        title = ""
        // Unless another group's field has been opened meanwhile.
        if isAdding { list.adding = nil }
        isFocused = false
    }
}
