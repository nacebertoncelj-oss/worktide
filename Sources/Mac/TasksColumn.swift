import BernaDesignSystem
import SwiftUI

/// Every task of the day, by project, with the ones on their own under "Others" among them.
/// Projects are optional. Everything is added, renamed and reordered in place.
struct TasksColumn: View {
    /// The cards scroll in their own box under the heading.
    let scrolls: Bool
    @EnvironmentObject private var store: DayStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var groupDrag = GroupDrag()
    /// Temporary (Nace, 2026-12-11, to choose): the round "+" in place of "New project".
    @AppStorage("trialPlusButton") private var trialPlusButton = false

    /// What is for editing leaves first going into focus and comes back last (Berna sequence).
    private var controlsMotion: Animation? {
        FocusSequence.controls(isFocusing: store.isFocusing, reduceMotion: reduceMotion)
    }

    /// The cards, top to bottom: the projects, with "Others" (the tasks on their own) at its place
    /// among them, as on the phone. A project whose tasks are all done leaves the list; one with no
    /// task today stays, ready for new ones. "Others" shows while it has tasks left or its field is
    /// open. In focus only cards with tasks left.
    private var cards: [Project?] {
        let ownShows = hasOpenTasks(nil) || (!store.isFocusing && store.adding == .task(nil))
        return store.groupOrder.compactMap { id -> Project?? in
            guard let id else { return ownShows ? .some(nil) : nil }
            guard let project = store.projects.first(where: { $0.id == id }) else { return nil }
            let shows = store.isFocusing
                ? hasOpenTasks(project.id)
                : store.tasks(in: project.id).isEmpty || hasOpenTasks(project.id)
            return shows ? .some(project) : nil
        }
    }

    private func hasOpenTasks(_ projectID: Project.ID?) -> Bool {
        store.tasks(in: projectID).contains { !$0.isDone }
    }

    /// Every task of the day is done.
    private var isAllDone: Bool {
        !store.dayTasks.isEmpty && store.dayTasks.allSatisfy(\.isDone)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BernaSpacing.sm) {
            HStack {
                Text("Tasks")
                    .font(BernaFont.footnoteStrong)
                    .foregroundStyle(BernaColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                // Focus is not the time for new projects.
                if !store.isFocusing {
                    if trialPlusButton {
                        PlusMenu()
                            .transition(.opacity.animation(controlsMotion))
                    } else {
                        Button { withAnimation(BernaMotion.standard) { store.adding = .project } } label: {
                            Label("New project", systemImage: "plus")
                        }
                        .buttonStyle(.berna(.secondary, size: .compact))
                        .help("New project (⇧⌘N)")
                        .transition(.opacity.animation(controlsMotion))
                    }
                }
            }
            // As tall as the Schedule heading, so the two cards start level.
            .frame(minHeight: BernaSize.controlCompact)
            .padding(.horizontal, BernaSpacing.xs)

            ColumnScroll(isOn: scrolls) {
                VStack(alignment: .leading, spacing: BernaSpacing.sm) {
                    if store.isLoading {
                        LoadingCard()
                            .transition(BernaTransition.fade)
                    } else {
                        if store.content.hasExamples, !store.isFocusing {
                            ExamplesNotice()
                                .transition(BernaTransition.fade.animation(controlsMotion))
                        }

                        if isAllDone {
                            Text("All done for today")
                                .font(BernaFont.footnote)
                                .foregroundStyle(BernaColor.textSecondary)
                                .padding(.horizontal, BernaSpacing.xs)
                                .transition(BernaTransition.fade)
                        }

                        // With ⌘N and no task selected a new task goes to "Others".
                        ForEach(Array(cards.enumerated()), id: \.element?.id) { index, project in
                            TaskListCard(project: project)
                                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(GroupDrag.space)) } action: {
                                    groupDrag.frames[project?.id] = $0
                                }
                                .animation(
                                    FocusSequence.card(index, isFocusing: store.isFocusing, reduceMotion: reduceMotion),
                                    value: store.isFocusing
                                )
                                .transition(BernaTransition.fade.animation(controlsMotion))
                        }
                    }

                    if !store.isFocusing {
                        Text("Drag a task onto the schedule to give it a time.")
                            .font(BernaFont.caption)
                            .foregroundStyle(BernaColor.textSecondary)
                            .padding(.horizontal, BernaSpacing.xs)
                            .transition(.opacity.animation(controlsMotion))
                    }
                }
                // A project's heading is dragged to move it up or down among the cards.
                .coordinateSpace(.named(GroupDrag.space))
                .environmentObject(groupDrag)
            }
        }
    }
}

/// The task list while the plan is still coming from iCloud.
private struct LoadingCard: View {
    var body: some View {
        WorktideCard(padding: WorktideMetrics.rowInset) {
            VStack(spacing: 0) {
                ForEach([0.7, 0.45, 0.6], id: \.self) { share in
                    HStack(spacing: BernaSpacing.sm) {
                        BernaSkeleton(.circle, height: WorktideMetrics.check)
                            .frame(width: BernaSize.icon)
                        BernaSkeleton()
                            .containerRelativeFrame(.horizontal) { width, _ in width * share }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, WorktideMetrics.rowPadding)
                    .frame(minHeight: WorktideMetrics.row)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Loading tasks")
    }
}

/// Shown while the example data is there: one click starts an empty plan.
private struct ExamplesNotice: View {
    @EnvironmentObject private var store: DayStore

    var body: some View {
        WorktideCard(padding: BernaSpacing.md) {
            HStack(spacing: BernaSpacing.sm) {
                VStack(alignment: .leading, spacing: BernaSpacing.xxs) {
                    Text("These are examples")
                        .font(BernaFont.footnoteStrong)
                        .foregroundStyle(BernaColor.textPrimary)
                    Text("Clear them when you are ready to plan your own day.")
                        .font(BernaFont.caption)
                        .foregroundStyle(BernaColor.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button("Keep") { withAnimation(BernaMotion.standard) { store.keepExamples() } }
                    .buttonStyle(.berna(.ghost, size: .compact))
                Button("Clear examples") { withAnimation(BernaMotion.standard) { store.clearExamples() } }
                    .buttonStyle(.berna(.secondary, size: .compact))
            }
        }
    }
}

/// One card of tasks: a project's, or with no project "Others", the tasks that stand on their own;
/// each with its name and menu on top.
private struct TaskListCard: View {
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
        WorktideCard(padding: WorktideMetrics.rowInset, isOutline: store.isFocusing) {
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
                            .overlay { if isDropTarget { DropLine() } }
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
                .transition(.opacity.animation(FocusSequence.controls(isFocusing: store.isFocusing, reduceMotion: reduceMotion)))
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

/// A project's name (double-click to rename) and its menu, or "Others", quiet as if disabled
/// (as on the phone), which only moves. The heading is dragged to move the card up or down.
private struct ProjectHeader: View {
    let project: Project?
    @Binding var isConfirmingDelete: Bool

    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var groupDrag: GroupDrag
    @AppStorage("trialRowMenu") private var trialRowMenu = LightTrial.RowMenu.current

    var body: some View {
        HStack(alignment: .center, spacing: BernaSpacing.sm) {
            if let project, store.editingProjectID == project.id {
                NameField(name: project.name, placeholder: "Project name", font: BernaFont.footnoteStrong) {
                    store.renameProject(project.id, to: $0)
                } onEnd: {
                    store.editingProjectID = nil
                }
            } else {
                Text(project?.name ?? "Others")
                    .font(BernaFont.footnoteStrong)
                    .focusFade(
                        store.isFocusing,
                        normal: project == nil ? BernaColor.iconSubtle : BernaColor.textPrimary,
                        focus: project == nil ? BernaColor.iconSubtle : BernaColor.textSecondary
                    )
                    .lineLimit(1)
                    .onTapGesture(count: 2) {
                        if let project, !store.isFocusing { store.editingProjectID = project.id }
                    }
                    .help(project == nil ? "Drag to move" : "Double-click to rename, drag to move")
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: BernaSpacing.sm)
            }

            // The project's menu, always there (Nace, 2026-11-17: in place of the "done" count).
            BernaRowMenu { menuItems }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .tint(trialRowMenu == .grey ? BernaColor.textSecondary : nil)
                .help(project == nil ? "Others options" : "Project options")
                // Not in focus: the list is then only ticked off.
                .opacity(store.isFocusing ? 0 : 1)
                .allowsHitTesting(!store.isFocusing)
        }
        .padding(.horizontal, WorktideMetrics.rowPadding)
        .frame(minHeight: WorktideMetrics.row)
        .contentShape(Rectangle())
        .pointerStyle(store.isFocusing ? nil : groupDrag.isDragging ? .grabActive : .grabIdle)
        .gesture(dragToMove, isEnabled: !store.isFocusing)
        .worktideMenu {
            guard !store.isFocusing else { return [] }
            let up = store.neighbourGroup(of: project?.id, -1), down = store.neighbourGroup(of: project?.id, 1)
            let moves: [MenuEntry] = [
                .button("Move Up", disabled: up == nil) { if let up { store.moveGroup(project?.id, to: up) } },
                .button("Move Down", disabled: down == nil) { if let down { store.moveGroup(project?.id, to: down) } },
            ]
            guard let project else { return moves }
            return [.button("Rename") { store.editingProjectID = project.id }] + moves + [
                .divider,
                .button("Delete Project", destructive: true) {
                    if store.taskCount(in: project.id) == 0 { store.deleteProject(project.id) } else { isConfirmingDelete = true }
                },
            ]
        }
    }

    /// Past the next card on screen, "Others" included: hidden projects (all done) do not count.
    @ViewBuilder
    private var menuItems: some View {
        let up = store.neighbourGroup(of: project?.id, -1), down = store.neighbourGroup(of: project?.id, 1)
        if let project {
            Button("Rename") { store.editingProjectID = project.id }
        }
        Button("Move Up") { if let up { change { store.moveGroup(project?.id, to: up) } } }
            .disabled(up == nil)
        Button("Move Down") { if let down { change { store.moveGroup(project?.id, to: down) } } }
            .disabled(down == nil)
        if let project {
            Divider()
            Button("Delete Project", role: .destructive) {
                // An empty project goes at once; one with tasks asks first.
                if store.taskCount(in: project.id) == 0 {
                    change { store.deleteProject(project.id) }
                } else {
                    isConfirmingDelete = true
                }
            }
        }
    }

    /// The card follows the pointer: over another card, it takes that card's place.
    private var dragToMove: some Gesture {
        DragGesture(coordinateSpace: .named(GroupDrag.space))
            .onChanged { value in
                groupDrag.isDragging = true
                guard let target = groupDrag.card(at: value.location), target != project?.id else { return }
                change { store.moveGroup(project?.id, to: target) }
            }
            .onEnded { _ in groupDrag.isDragging = false }
    }

    private func change(_ action: () -> Void) {
        withAnimation(BernaMotion.standard, action)
    }
}

/// Where each card is while a heading is dragged.
private final class GroupDrag: ObservableObject {
    static let space = "tasksColumn"
    /// Not published: only read while dragging.
    var frames: [Project.ID?: CGRect] = [:]
    @Published var isDragging = false

    /// The card under the pointer; `.none` between cards.
    func card(at point: CGPoint) -> Project.ID?? {
        frames.first { $0.value.contains(point) }.map(\.key)
    }
}

/// Temporary (Nace, 2026-12-11, to choose in Settings): the phone's round "+" on glass, with
/// "New Task" (under "Others") and "New Project".
private struct PlusMenu: View {
    @EnvironmentObject private var store: DayStore

    var body: some View {
        Menu {
            Button("New Task") { withAnimation(BernaMotion.standard) { store.adding = .task(nil) } }
            Button("New Project") { withAnimation(BernaMotion.standard) { store.adding = .project } }
        } label: {
            Image(systemName: "plus")
                .font(BernaFont.headline)
                .foregroundStyle(BernaColor.textPrimary)
                .frame(width: BernaSize.controlCompact, height: BernaSize.controlCompact)
                .bernaFloating(in: Circle(), interactive: true)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("New task or project")
        .accessibilityLabel("Add")
    }
}

/// The accent line that shows where a dragged task will be inserted.
private struct DropLine: View {
    @Environment(\.bernaTheme) private var theme

    var body: some View {
        Capsule()
            .fill(theme.accent)
            .frame(height: BernaSpacing.xxs)
    }
}

/// A name edited in place. Enter, or clicking elsewhere, keeps the new name; Esc, or an emptied
/// field, keeps the old one.
private struct NameField: View {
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

private struct TaskRow: View {
    let task: PlanTask

    @EnvironmentObject private var store: DayStore
    @AppStorage("trialGrips") private var trialGrips = LightTrial.Grips.always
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
                // In focus a task is only ticked: no grip. Trial "On hover": only under the pointer.
                .opacity(store.isFocusing || (trialGrips == .hover && !isHovered) ? 0 : 1)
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

            if let start = task.start {
                TimeSlotLabel(text: "Start \(DayPlan.timeLabel(start))")
                    .background(BernaColor.fill, in: Capsule())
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
}

/// The start time at the end of a scheduled task's row.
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

// MARK: - Adding in place

/// "Add task" as a row of the list: its "+" stands under the tasks' circles and its label under
/// their names, and the whole row lights up under the pointer like a task.
private struct AddTaskButton: View {
    let action: () -> Void

    @Environment(\.bernaTheme) private var theme
    @AppStorage("trialAddTask") private var trialAddTask = LightTrial.AddTask.current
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
                    .foregroundStyle(trialAddTask == .accentPlus ? theme.accentText : textColor)
                    .accessibilityHidden(true)
                Text("Add task")
                    .font(BernaFont.footnoteStrong)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            // Quiet, so the tasks have the attention (Nace, 2026-12-08, as on the phone).
            .foregroundStyle(textColor)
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

    private var textColor: Color {
        trialAddTask == .current ? BernaColor.iconSubtle : BernaColor.textSecondary
    }
}

/// The field "Add task" turns into: Enter adds the task and stays for the next one, the "x" or
/// Esc turns it back into the button.
private struct NewTaskRow: View {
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

/// The popup for a new project (Nace, 2026-11-16: a popup, not a card in the list). It opens
/// over the window from "New project" or ⇧⌘N; Return creates, Escape or a click outside cancels.
struct NewProjectPopup: View {
    @EnvironmentObject private var store: DayStore
    @Environment(\.bernaTheme) private var theme
    @State private var name = ""
    @FocusState private var isFocused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        ZStack {
            BernaColor.scrim
                .ignoresSafeArea()
                .onTapGesture(perform: close)

            VStack(alignment: .leading, spacing: BernaSpacing.md) {
                Text("New project")
                    .font(BernaFont.subheadlineStrong)
                    .foregroundStyle(BernaColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                TextField("Project name", text: $name)
                    .textFieldStyle(.plain)
                    .font(BernaFont.footnote)
                    .foregroundStyle(BernaColor.textPrimary)
                    .tint(theme.accent)
                    .focused($isFocused)
                    .onSubmit(add)
                    .padding(.horizontal, BernaSpacing.md)
                    .frame(height: BernaSize.controlSmall)
                    .background(BernaColor.fill, in: RoundedRectangle(cornerRadius: BernaRadius.md, style: .continuous))

                HStack(spacing: BernaSpacing.sm) {
                    Spacer()
                    Button("Cancel", action: close)
                        .buttonStyle(.berna(.ghost, size: .compact))
                        .keyboardShortcut(.cancelAction)
                    Button("Create", action: add)
                        .buttonStyle(.berna(.primary, size: .compact))
                        .disabled(trimmed.isEmpty)
                }
            }
            .padding(BernaSpacing.lg)
            .frame(width: WorktideMetrics.popupWidth)
            // Solid under the glass edge: the popup stands above the dimmed window.
            .background { BernaGlassSurface() }
            .background(BernaColor.backgroundGrouped, in: RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous))
        }
        .onAppear { isFocused = true }
    }

    private func add() {
        guard !trimmed.isEmpty else { return }
        // At the top, where it is seen (Nace, 2026-12-08, as on the phone).
        let id = store.addProject(trimmed, atTop: true).id
        name = ""
        withAnimation(BernaMotion.standard) { store.adding = .task(id) }
    }

    private func close() {
        guard store.adding == .project else { return }
        withAnimation(BernaMotion.standard) { store.adding = nil }
    }
}
