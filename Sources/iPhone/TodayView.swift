import BernaDesignSystem
import SwiftUI

/// The tasks outside any project (`nil`), or one project's tasks.
private struct TaskGroup: Hashable {
    var projectID: Project.ID?
}

/// A place in the list that has a frame: a dragged task lands by these.
private enum Slot: Hashable {
    case task(PlanTask.ID)
    case header(TaskGroup)
    case end(TaskGroup)
}

/// Where a dragged task goes when dropped.
private enum DropTarget: Equatable {
    case before(PlanTask.ID)
    case end(TaskGroup)
}

/// What the rows of the list share: which one is being edited, added to, swiped or dragged.
@MainActor
private final class TodayList: ObservableObject {
    /// The coordinate space of the scrolling content: frames in it stay put while the list scrolls.
    static let space = "todayList"

    /// The task whose name is being edited.
    @Published var editingID: PlanTask.ID?
    /// The group whose "new task" field is open.
    @Published var adding: TaskGroup?
    /// The task whose "Delete" a swipe has uncovered.
    @Published var swipedID: PlanTask.ID?
    /// The task being dragged: where the finger is, how far below the row's top it holds it,
    /// and the row's frame when it was lifted.
    @Published var drag: (id: PlanTask.ID, y: CGFloat, grab: CGFloat, frame: CGRect)?
    @Published var target: DropTarget?
    /// The project being named: a new one (`nil` id) or one being renamed.
    @Published var naming: (id: Project.ID?, isShown: Bool) = (nil, false)
    @Published var projectName = ""
    /// The project asked about before it is deleted with its tasks.
    @Published var deleting: Project?
    /// Tasks just ticked: they stay a moment, struck through, before they leave the list.
    @Published var leaving: Set<PlanTask.ID> = []
    /// The last tick or delete, offered to undo at the bottom of the screen.
    @Published var undo: UndoOffer?

    /// Where each row is, in `space`. Not published: it is only read while dragging.
    var frames: [Slot: CGRect] = [:]
    /// When a press and hold last had the finger down: lifting the finger after it is not a tap.
    var heldAt: Date?

    /// A task was ticked: it stays in the list a moment, and the tick can be undone.
    func ticked(_ id: PlanTask.ID, revert: @escaping () -> Void) {
        leaving.insert(id)
        offerUndo("Done", for: id, revert: revert)
        Task {
            try? await Task.sleep(for: .seconds(BernaMotion.interstitialHold))
            withAnimation(phoneMotion(BernaMotion.standard)) { _ = leaving.remove(id) }
        }
    }

    /// Shows "Undo" in place of the focus button for a few seconds (longer with VoiceOver,
    /// which also hears of it).
    func offerUndo(_ message: String, for id: PlanTask.ID, revert: @escaping () -> Void) {
        let offer = UndoOffer(message: message, taskID: id, revert: revert)
        withAnimation(phoneMotion(BernaMotion.fast)) { undo = offer }
        AccessibilityNotification.Announcement("\(message). Undo available.").post()
        Task {
            try? await Task.sleep(for: UIAccessibility.isVoiceOverRunning ? PhoneMetrics.undoTime * 3 : PhoneMetrics.undoTime)
            if undo == offer { withAnimation(phoneMotion(BernaMotion.fast)) { undo = nil } }
        }
    }

    /// The finger moved: the task would land by the row nearest to it.
    func drag(to y: CGFloat, in store: DayStore) {
        guard let id = drag?.id else { return }
        drag?.y = y
        // The dragged task's own row is the gap it leaves: the rows around it decide.
        let nearest = frames.filter { $0.key != .task(id) }
            .min { distance(from: y, to: $0.value) < distance(from: y, to: $1.value) }
        guard let (slot, frame) = nearest else { return }
        switch slot {
        case let .task(other):
            guard let group = store.task(other).map({ TaskGroup(projectID: $0.projectID) }) else { return }
            target = y < frame.midY ? .before(other) : after(other, in: group, store)
        case let .header(group):
            target = open(group, store).first { $0.id != id }.map { .before($0.id) } ?? .end(group)
        case let .end(group):
            target = .end(group)
        }
        // Where it already is: nothing to show.
        if target == .before(id) || target == after(id, in: TaskGroup(projectID: store.task(id)?.projectID), store) {
            target = nil
        }
    }

    func drop(in store: DayStore) {
        if let id = drag?.id {
            switch target {
            case let .before(other): store.moveTask(id, before: other)
            case let .end(group): store.moveTask(id, toEndOf: group.projectID)
            case nil: break
            }
        }
        drag = nil
        target = nil
    }

    private func open(_ group: TaskGroup, _ store: DayStore) -> [PlanTask] {
        // In the user's own order: a task just ticked stays in its place until it leaves.
        store.dayTasks.filter { $0.projectID == group.projectID && (!$0.isDone || leaving.contains($0.id)) }
    }

    /// Just under `id`: above the next task of its group (not the dragged one), or at the group's end.
    private func after(_ id: PlanTask.ID, in group: TaskGroup, _ store: DayStore) -> DropTarget {
        let tasks = open(group, store).filter { $0.id == id || $0.id != drag?.id }
        guard let index = tasks.firstIndex(where: { $0.id == id }), index + 1 < tasks.count else { return .end(group) }
        return .before(tasks[index + 1].id)
    }

    private func distance(from y: CGFloat, to frame: CGRect) -> CGFloat {
        y < frame.minY ? frame.minY - y : max(0, y - frame.maxY)
    }
}

/// `animation`, or none under Reduce Motion.
private func phoneMotion(_ animation: Animation) -> Animation? {
    UIAccessibility.isReduceMotionEnabled ? nil : animation
}

/// How long focus has run at `date`, as "0:42"; `nil` outside focus.
private func focusTime(since start: Date?, at date: Date) -> String? {
    guard let start else { return nil }
    return Duration.seconds(max(0, date.timeIntervalSince(start))).formatted(.time(pattern: .hourMinute))
}

/// What the "Undo" at the bottom of the screen undoes.
private struct UndoOffer: Equatable {
    let id = UUID()
    let message: String
    /// The task it is about.
    let taskID: PlanTask.ID
    /// Takes back exactly this change, not whatever came last (QA 2026-12-08).
    let revert: () -> Void

    static func == (a: UndoOffer, b: UndoOffer) -> Bool { a.id == b.id }
}

/// Where a scheduled, unfinished task stands against the clock.
private enum TimeMark {
    /// On the schedule right now.
    case now
    /// The first one still to come, while nothing is on right now.
    case next
    /// Its time is over and it is not done.
    case late
}

/// The phone's one screen: the orb and the day's tasks by project, to tick off and to edit.
///
/// In focus the screen steps back for the orb: it goes black, the orb grows and comes alive, the
/// list loses its card and its details, the heading shows how long focus has run, and the list
/// can only be ticked off: nothing is added, renamed, moved or deleted (Nace, 2026-12-07).
struct TodayView: View {
    @EnvironmentObject private var store: DayStore
    /// How many projects sit above "Others" (this phone only, not synced).
    @AppStorage("othersPlace") private var othersPlace = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var list = TodayList()
    /// The keyboard is up.
    @State private var isTyping = false
    @EnvironmentObject private var shield: FocusShield
    /// "Other apps stay locked while you’re in focus." is shown; a new id each time focus starts.
    @State private var lockBanner: UUID?

    var body: some View {
        ScrollViewReader { scroll in
            screen
                // While tasks are being added, the field rests the same distance above the
                // keyboard: once the keyboard is up, and after every new task (the new row
                // would otherwise push the field under the keyboard).
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                    restListOnKeyboard(scroll)
                }
                .onChange(of: store.listedTasks.count) { restListOnKeyboard(scroll) }
                // As the keyboard starts to rise, so the list goes to its place in one move
                // with it instead of stopping short first.
                .onChange(of: isTyping) { restListOnKeyboard(scroll) }
                // iOS brings the field into view by itself, sometimes after the keyboard is
                // up; whenever the list comes to rest while adding, it is sent to the field.
                .onScrollPhaseChange { _, phase in
                    if phase == .idle { restListOnKeyboard(scroll) }
                }
        }
        .environmentObject(list)
        // Focus starts (here or on the Mac): the keyboard closes and what was typed is kept, as
        // when the keyboard is closed by hand; a field stays until then. The list is only ticked
        // off now.
        .onChange(of: store.isFocusing) { _, isFocusing in
            guard isFocusing else {
                lockBanner = nil
                return
            }
            endTyping()
            // Only for focus that begins now, not one already on at launch or from the first fetch.
            if shield.willLock, store.focusIsFresh() { showLockBanner() }
            #if DEBUG
            // App Store screenshots: the banner without Screen Time (the simulator has none).
            if CommandLine.arguments.contains("-demo") { showLockBanner() }
            #endif
        }
        // One message at a time: "Undo" takes the banner's place.
        .onChange(of: list.undo) { _, undo in
            if undo != nil { withAnimation(bannerMotion) { lockBanner = nil } }
        }
        // A dragged task gone meanwhile (deleted on the Mac): the drag ends, so the list does not
        // stay locked under a lifted task.
        .onChange(of: store.listedTasks.map(\.id)) { _, ids in
            if let id = list.drag?.id, !ids.contains(id) {
                list.drag = nil
                list.target = nil
            }
        }
        .alert(
            list.naming.id == nil ? "New project" : "Rename project",
            isPresented: Binding { list.naming.isShown } set: { list.naming.isShown = $0 }
        ) {
            TextField("Project name", text: $list.projectName)
            Button("Cancel", role: .cancel) {}
            Button(list.naming.id == nil ? "Add" : "Rename", action: nameProject)
        }
        .confirmationDialog(
            "Delete “\(list.deleting?.name ?? "")” and all its tasks?",
            isPresented: Binding { list.deleting != nil } set: { if !$0 { list.deleting = nil } },
            titleVisibility: .visible
        ) {
            Button("Delete project", role: .destructive) {
                guard let project = list.deleting else { return }
                withAnimation(reduceMotion ? nil : BernaMotion.standard) { store.deleteProject(project.id) }
            }
        }
    }

    private func nameProject() {
        let name = list.projectName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        withAnimation(reduceMotion ? nil : BernaMotion.standard) {
            if let id = list.naming.id {
                store.renameProject(id, to: name)
            } else {
                // At the top, where it is seen (Nace, 2026-12-08).
                store.addProject(name, atTop: true)
            }
        }
    }

    /// Closes the keyboard; the row being typed in saves itself when it loses it.
    private func endTyping() {
        list.swipedID = nil
        guard isTyping else { return }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func restListOnKeyboard(_ scroll: ScrollViewProxy) {
        // The row being typed in: a new task's, or a task's name being edited.
        let slot = list.adding.map { Slot.end($0) } ?? list.editingID.map { Slot.task($0) }
        guard let slot else { return }
        Task {
            // After the list has taken in the new row: the field is where it will be.
            try? await Task.sleep(for: .milliseconds(50))
            withAnimation(reduceMotion ? nil : BernaMotion.standard) {
                scroll.scrollTo(slot, anchor: .bottom)
            }
        }
    }

    /// The fade at the list's edges: long and slow under the focus button; while typing only
    /// the gap above the keyboard, so the row being typed in is never faded.
    private var listFade: CGFloat { isTyping ? PhoneMetrics.typingGap : PhoneMetrics.listFade }

    /// The projects with something to show: open tasks, or no task today at all (ready for new
    /// ones). A project whose tasks are all done leaves the list.
    private var projectGroups: [TaskGroup] {
        store.projects.map { TaskGroup(projectID: $0.id) }.filter { group in
            store.tasks(in: group.projectID).isEmpty || !openTasks(in: group).isEmpty
        }
    }

    private func openTasks(in group: TaskGroup) -> [PlanTask] {
        // A ticked task leaves the list after a moment; the orb keeps count of it.
        // In the user's own order: a task just ticked stays in its place until it leaves.
        store.dayTasks.filter { $0.projectID == group.projectID && (!$0.isDone || list.leaving.contains($0.id)) }
    }

    /// Every task of the day is done.
    private var isAllDone: Bool {
        !store.dayTasks.isEmpty && store.dayTasks.allSatisfy(\.isDone) && list.leaving.isEmpty
    }

    /// Where each scheduled, unfinished task stands at `date`: on now, next, or late.
    private func timeMarks(at date: Date) -> [PlanTask.ID: TimeMark] {
        guard store.isToday else { return [:] }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        let hour = Double(parts.hour ?? 0) + Double(parts.minute ?? 0) / 60
        var marks: [PlanTask.ID: TimeMark] = [:]
        let open = store.scheduled.filter { !$0.isDone }
        for task in open {
            guard let start = task.start else { continue }
            if start <= hour, hour < start + task.duration { marks[task.id] = .now }
            if start + task.duration <= hour { marks[task.id] = .late }
        }
        if !marks.values.contains(.now), let next = open.first(where: { ($0.start ?? 0) > hour }) {
            marks[next.id] = .next
        }
        return marks
    }

    private var screen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BernaSpacing.sm) {
                if isAllDone {
                    Text("All done for today")
                        .font(BernaFont.subheadline)
                        .foregroundStyle(BernaColor.textSecondary)
                        .transition(.opacity)
                }
                Group {
                    if store.isLoading {
                        // The plan is still coming from iCloud.
                        GlassList {
                            BernaSkeletonRow(width: PhoneMetrics.orb * 0.6)
                            BernaSkeletonRow(width: PhoneMetrics.orb * 0.4)
                            BernaSkeletonRow(width: PhoneMetrics.orb * 0.5)
                        }
                        .accessibilityElement()
                        .accessibilityLabel("Loading tasks")
                    } else {
                        if store.content.hasExamples, !store.isFocusing {
                            ExamplesRow().transition(.opacity.animation(controlsMotion))
                        }
                        sections
                    }
                }
                .animation(reduceMotion ? nil : BernaMotion.standard, value: store.listedTasks)
                // The rows make room for a dragged task.
                .animation(reduceMotion ? nil : BernaMotion.fast, value: list.target)
                .animation(reduceMotion ? nil : BernaMotion.standard, value: store.projects)
            }
            // The lifted task, under the finger.
            .overlay(alignment: .topLeading) {
                if let drag = list.drag, let task = store.task(drag.id) {
                    TodayDragPreview(title: task.title)
                        .frame(width: drag.frame.width, height: drag.frame.height)
                        .offset(x: drag.frame.minX, y: drag.y - drag.grab)
                        .allowsHitTesting(false)
                        .transition(BernaTransition.pop)
                }
            }
            .coordinateSpace(.named(TodayList.space))
            .padding(.horizontal, BernaSpacing.lg)
            // A tap beside the card closes the keyboard, which keeps what was typed as a task.
            .frame(maxWidth: .infinity, alignment: .top)
            .background {
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: endTyping)
            }
            // As long as the fade, so the first row is clear at rest.
            .padding(.top, listFade)
            // As long as the fade, so the end of the list is clear when scrolled down.
            .padding(.bottom, listFade)
        }
        .scrollDismissesKeyboard(.immediately)
        // The list stays put under a task that is being dragged.
        .scrollDisabled(list.drag != nil)
        // The list fades out slowly where it runs under the focus button and the status bar
        // (Berna pattern "list under fixed content"). Applied before the orb, so the orb stays whole.
        .bernaScrollEdgeFade(listFade)
        // The list lives in a fixed box under the orb: its top stays put and rows fade out
        // there when scrolled up, as they do at the bottom.
        .padding(.top, PhoneMetrics.band)
        .background(alignment: .top) {
            OrbBand().padding(.horizontal, BernaSpacing.lg)
                .contentShape(Rectangle())
                .onTapGesture(perform: endTyping)
        }
        // Room for the focus button, which stays at the bottom of the screen: the keyboard
        // covers it instead of lifting it.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // Under the keyboard the button needs no room, so the list comes down to the keyboard.
            Color.clear.frame(
                height: isTyping ? 0 : BernaSize.controlMedium + BernaSpacing.sm
            )
        }
        .overlay {
            // After a tick or a delete, "Undo" takes the focus button's place for a few seconds.
            VStack(spacing: BernaSpacing.sm) {
                if lockBanner != nil {
                    LockBanner { withAnimation(bannerMotion) { lockBanner = nil } }
                        .transition(reduceMotion ? BernaTransition.fade : BernaTransition.pop)
                }
                if let offer = list.undo {
                    UndoBar(message: offer.message) {
                        withAnimation(reduceMotion ? nil : BernaMotion.standard) {
                            offer.revert()
                            list.leaving.remove(offer.taskID)
                            list.undo = nil
                        }
                    }
                    .transition(BernaTransition.pop)
                } else {
                    FocusBar()
                }
            }
                .padding(.horizontal, BernaSpacing.lg)
                .padding(.bottom, BernaSpacing.sm)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        // The lock at the bottom left, mirroring the "+": the one place to choose the apps that
        // lock in focus (v2 spec). Not in focus: apps are not unlocked by editing the list.
        .overlay(alignment: .bottomLeading) {
            if !isTyping, !store.isFocusing {
                LockButton()
                    .padding(.horizontal, BernaSpacing.lg)
                    .padding(.bottom, BernaSpacing.sm)
                    .transition(BernaTransition.pop.animation(controlsMotion))
            }
        }
        // The "+" for a new task on its own or a new project, at the bottom right; not in focus or
        // while typing.
        .overlay(alignment: .bottomTrailing) {
            if !isTyping, !store.isFocusing {
                AddTaskButton()
                    .padding(.horizontal, BernaSpacing.lg)
                    .padding(.bottom, BernaSpacing.sm)
                    .transition(BernaTransition.pop.animation(controlsMotion))
            }
        }
        // As in Notes: while typing, a tick at the top confirms and closes the keyboard; Return
        // on the keyboard goes on to the next task.
        .overlay(alignment: .topTrailing) {
            if isTyping {
                BernaIconButton(systemImage: "checkmark", label: "Done", variant: .accent) {
                    // The row that is being typed in saves itself when it loses the keyboard.
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
                    )
                }
                .padding(.trailing, BernaSpacing.lg)
                .padding(.top, BernaSpacing.sm)
                .transition(BernaTransition.pop)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            withAnimation(reduceMotion ? nil : BernaMotion.fast) { isTyping = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(reduceMotion ? nil : BernaMotion.fast) { isTyping = false }
        }
        // The Edges backdrop behind the glass cards, in focus too.
        .background { WorktideBackdrop() }
        // Into focus and out, as a sequence (Nace, 2026-12-08; Berna "Mode change: a sequence"),
        // also when the Mac starts focus.
        .animation(reduceMotion ? nil : BernaMotion.calm, value: store.isFocusing)
    }

    private var bannerMotion: Animation? { reduceMotion ? nil : BernaMotion.standard }

    /// Once focus has settled, says that the chosen apps are locked, for as long as "Undo" stays.
    private func showLockBanner() {
        let id = UUID()
        Task {
            if !reduceMotion { try? await Task.sleep(for: .seconds(PhoneMetrics.bannerDelay)) }
            guard store.isFocusing, list.undo == nil else { return }
            withAnimation(bannerMotion) { lockBanner = id }
            AccessibilityNotification.Announcement(LockBanner.text).post()
            try? await Task.sleep(for: UIAccessibility.isVoiceOverRunning ? PhoneMetrics.undoTime * 3 : PhoneMetrics.undoTime)
            if lockBanner == id { withAnimation(bannerMotion) { lockBanner = nil } }
        }
    }

    private var controlsMotion: Animation? {
        FocusSequence.controls(isFocusing: store.isFocusing, reduceMotion: reduceMotion)
    }

    private func cardMotion(_ index: Int) -> Animation? {
        FocusSequence.card(index, isFocusing: store.isFocusing, reduceMotion: reduceMotion)
    }

    // MARK: The list

    /// First the tasks on their own, without a heading; then every project on a card of its
    /// own, its heading above the card (Nace, 2026-12-08: "H2"). In focus the cards stay, as
    /// outlines only (Nace, 2026-12-08: "B · obrobe").
    private var sections: some View {
        TimelineView(.everyMinute) { context in
            let marks = timeMarks(at: context.date)
            let groups = orderedGroups.filter(showsGroup)
            VStack(alignment: .leading, spacing: store.isFocusing ? BernaSpacing.lg : BernaSpacing.xl) {
                ForEach(Array(groups.enumerated()), id: \.element) { index, group in
                    groupCard(group, marks: marks)
                        .animation(cardMotion(index), value: store.isFocusing)
                        // Projects with nothing left to do leave with the editing things.
                        .transition(.opacity.animation(controlsMotion))
                }
            }
        }
    }

    private var own: TaskGroup { TaskGroup(projectID: nil) }

    /// "Others" sits among the projects, before the project at `othersPlace` (this phone only).
    private var orderedGroups: [TaskGroup] {
        let above = projectGroups.prefix { group in
            (store.projects.firstIndex { $0.id == group.projectID } ?? 0) < othersPlace
        }
        return Array(above) + [own] + projectGroups.dropFirst(above.count)
    }

    /// The group shows anything at all. In focus only groups with tasks left.
    private func showsGroup(_ group: TaskGroup) -> Bool {
        if store.isFocusing { return !openTasks(in: group).isEmpty }
        return group.projectID != nil || !openTasks(in: group).isEmpty || showsAddRow(for: group)
    }

    /// A group's tasks, and its "Add task" row where there is one.
    @ViewBuilder
    private func rows(of group: TaskGroup, marks: [PlanTask.ID: TimeMark]) -> some View {
        ForEach(openTasks(in: group)) { task in
            // Where a dragged task would land, the rows make room for it, as in Reminders.
            if list.target == .before(task.id) { dragGap }
            TodayTaskRow(task: task, mark: marks[task.id])
        }
        if list.target == .end(group) { dragGap }
        // In focus the list is only ticked off: nothing is added (Nace, 2026-12-07).
        if showsAddRow(for: group) {
            AddTaskRow(group: group)
                .transition(.opacity.animation(controlsMotion))
        }
    }

    /// The room a dragged task would land in: as tall as its row.
    private var dragGap: some View {
        Color.clear.frame(height: list.drag?.frame.height ?? 0)
    }

    /// A group on a card of its own, a project's heading above it. In focus only the card's outline.
    private func groupCard(_ group: TaskGroup, marks: [PlanTask.ID: TimeMark]) -> some View {
        VStack(alignment: .leading, spacing: BernaSpacing.xs) {
            // "Others" too has a heading, quiet, as in Reminders (Nace, 2026-12-10).
            ProjectHeading(project: project(of: group), group: group)
                .padding(.leading, BernaSpacing.lg)
                .padding(.trailing, BernaSpacing.sm)
            GlassList(surface: store.isFocusing ? .outline : .glass) { rows(of: group, marks: marks) }
        }
    }

    private func project(of group: TaskGroup) -> Project? {
        store.projects.first { $0.id == group.projectID }
    }

    /// Whether a group ends with its "Add task" row: every project, and the tasks on their own
    /// once there are some (the first comes from the "+"). Not in focus.
    private func showsAddRow(for group: TaskGroup) -> Bool {
        // In focus only a field still being typed in, until the keyboard closes and keeps it.
        guard !store.isFocusing else { return list.adding == group }
        return list.adding == group || group.projectID != nil || !openTasks(in: group).isEmpty
    }
}

/// The "+" at the bottom right: a new task on its own, at the top of the list without a heading,
/// or a new project (Nace, 2026-12-08). A project's tasks come from the row at its end.
private struct AddTaskButton: View {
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

/// The orb, floating on the mist with no card behind it.
private struct OrbBand: View {
    @EnvironmentObject private var store: DayStore

    var body: some View {
        // In focus the orb draws how long focus has run with its own points; there is no date
        // (Nace, 2026-12-07: "B3").
        TimelineView(.everyMinute) { context in
            let time = focusTime(since: store.focusStart, at: context.date)
            OrbView(
                doneCount: store.doneCount, side: PhoneMetrics.orb, isActive: store.isFocusing, digits: time
            )
            .accessibilityValue(time.map { "Focus \($0)" } ?? "")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, BernaSpacing.sm)
        // No card: the orb floats on the mist (Nace, 2026-11-15).
    }
}

/// A project's name over its tasks. Press and hold for its menu.
private struct ProjectHeading: View {
    let project: Project?
    let group: TaskGroup

    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var list: TodayList
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("othersPlace") private var othersPlace = 0

    private var name: String { project?.name ?? "Others" }

    var body: some View {
        HStack(spacing: BernaSpacing.sm) {
            Text(name)
                .font(BernaFont.headline)
                // One size in and out of focus: a changing size moved the name apart from its card
                // on the way into focus; only the colour quietens. "Others" is quiet throughout,
                // as if disabled (Nace, 2026-12-10: as in Reminders).
                .focusFade(
                    store.isFocusing,
                    normal: project == nil ? BernaColor.iconSubtle : BernaColor.textPrimary,
                    focus: project == nil ? BernaColor.iconSubtle : BernaColor.textSecondary
                )
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.vertical, BernaSpacing.xs)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: BernaRadius.md, style: .continuous))
        // The system menu (Nace, 2026-12-08, to try): our own press lost to the list's scrolling.
        // Also the VoiceOver way to these actions.
        .contextMenu {
            // Grey icons: a project's menu is a secondary thing (Nace, 2026-12-08).
            if !store.isFocusing {
                if let project { menu(for: project).tint(BernaColor.textSecondary) } else { othersMenu.tint(BernaColor.textSecondary) }
            }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(TodayList.space)) } action: {
            list.frames[.header(group)] = $0
        }
        .onDisappear { list.frames[.header(group)] = nil }
    }

    @ViewBuilder
    private func menu(for project: Project) -> some View {
        // Past the next project on screen: hidden ones (all done) do not count.
        let up = store.projectStep(project.id, -1), down = store.projectStep(project.id, 1)
        // Right below or above "Others", a project moves past it: only "Others"'s place changes.
        let index = store.projects.firstIndex { $0.id == project.id } ?? 0
        let place = min(othersPlace, store.projects.count)
        Button("Rename", systemImage: "pencil") {
            list.projectName = project.name
            list.naming = (project.id, true)
        }
        Button("Move Up", systemImage: "arrow.up") {
            if index == place {
                withAnimation(motion) { othersPlace = place + 1 }
            } else if let up {
                withAnimation(motion) { store.moveProject(project.id, by: up) }
            }
        }
        .disabled(up == nil && index != place)
        Button("Move Down", systemImage: "arrow.down") {
            if index == place - 1 {
                withAnimation(motion) { othersPlace = place - 1 }
            } else if let down {
                withAnimation(motion) { store.moveProject(project.id, by: down) }
            }
        }
        .disabled(down == nil && index != place - 1)
        Divider()
        Button("Delete Project", systemImage: "trash", role: .destructive) {
            // A project with tasks is asked about first: they go with it, on every day.
            if store.taskCount(in: project.id) > 0 {
                list.deleting = project
            } else {
                withAnimation(motion) { store.deleteProject(project.id) }
            }
        }
    }

    /// "Others" only moves: it cannot be renamed or deleted.
    @ViewBuilder
    private var othersMenu: some View {
        let place = min(othersPlace, store.projects.count)
        Button("Move Up", systemImage: "arrow.up") {
            withAnimation(motion) { othersPlace = place - 1 }
        }
        .disabled(place == 0)
        Button("Move Down", systemImage: "arrow.down") {
            withAnimation(motion) { othersPlace = place + 1 }
        }
        .disabled(place == store.projects.count)
    }

    private var motion: Animation? { reduceMotion ? nil : BernaMotion.standard }
}

/// One task: tap the tick to tick it and the name to edit it; swipe left to delete it, right to
/// move it to tomorrow; press and hold to drag it to another place, also another project. No
/// menu (Nace, 2026-12-08). In focus the whole row only ticks.
/// A scheduled task shows its start.
private struct TodayTaskRow: View {
    let task: PlanTask
    /// Where the task stands against the clock, if it is scheduled and not done.
    var mark: TimeMark?

    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var list: TodayList
    @Environment(\.bernaTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var name = ""
    @FocusState private var isFocused: Bool

    private var isEditing: Bool { list.editingID == task.id }
    private var isDragged: Bool { list.drag?.id == task.id }
    private var isFocus: Bool { store.isFocusing }
    /// One size in and out of focus, so the list does not jump when focus starts.
    private var titleFont: Font { BernaFont.callout }
    /// The name's colour out of focus and in it.
    private func titleColor(inFocus: Bool) -> Color {
        if task.isDone { return BernaColor.textTertiary }
        return inFocus ? BernaColor.textSecondary : BernaColor.textPrimary
    }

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

    private func toggle() {
        let wasDone = task.isDone, id = task.id
        withAnimation(phoneMotion(BernaMotion.standard)) { store.toggleDone(id) }
        // A tick stays a moment, struck through, and can be undone; a tick taken back in that
        // moment keeps the task in the list, and its "Undo" goes.
        if wasDone {
            list.leaving.remove(id)
            if list.undo?.taskID == id { list.undo = nil }
        } else {
            list.ticked(id) { [store] in
                if store.task(id)?.isDone == true { store.toggleDone(id) }
            }
        }
    }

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
                // At the largest text sizes the time goes under the name, which keeps the width.
                if typeSize.isAccessibilitySize, let start = task.start { timeLabel(start) }
            }
            // The name takes all the room the row has before it wraps.
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)

            if !typeSize.isAccessibilitySize, let start = task.start {
                timeLabel(start)
            }
        }
        .padding(.horizontal, BernaSpacing.lg)
        // One height in and out of focus, so the list stays put when focus starts.
        .padding(.vertical, BernaSpacing.md)
        .frame(minHeight: BernaSize.rowMinHeight)
        .contentShape(Rectangle())
    }

    /// "Now" or "Next" and the start time.
    private func timeLabel(_ start: Double) -> some View {
                HStack(spacing: BernaSpacing.xs) {
                    if let markLabel {
                        Text(markLabel)
                            .font(BernaFont.subheadlineStrong)
                            .focusFade(isFocus, normal: markColor(inFocus: false), focus: markColor(inFocus: true))
                    }
                    Text(DayPlan.timeLabel(start))
                        .font(BernaFont.subheadline)
                        .monospacedDigit()
                        .focusFade(
                            isFocus,
                            normal: mark == .late ? markColor(inFocus: false) : BernaColor.textTertiary,
                            focus: mark == .late ? markColor(inFocus: true) : BernaColor.textTertiary
                        )
                }
                .fixedSize()
    }

    /// Done or not, and where it stands against the clock, for VoiceOver.
    private var accessibilityStatus: String {
        var parts = [task.isDone ? "Done" : "Not done"]
        if let markLabel { parts.append(markLabel) } else if mark == .late { parts.append("Late") }
        if let start = task.start { parts.append(DayPlan.timeLabel(start)) }
        return parts.joined(separator: ", ")
    }

    private var markLabel: String? {
        switch mark {
        case .now: "Now"
        case .next: "Next"
        case .late, nil: nil
        }
    }

    /// The accent for "Now" and "Next", the warning colour for a late task; grey in focus,
    /// where the orb is the only colour on screen.
    private func markColor(inFocus: Bool) -> Color {
        if inFocus { return BernaColor.textSecondary }
        return mark == .late ? BernaColor.warning : theme.accentText
    }

    /// Saves the new name; an empty one keeps the old.
    private func rename() {
        guard isEditing else { return }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty { store.rename(task.id, to: trimmed) }
        list.editingID = nil
    }

    private var check: some View {
        ZStack {
            // In focus the tick has no colour: the orb is the only accent on screen.
            Circle().fill(task.isDone ? (isFocus ? BernaColor.fill : theme.accent) : .clear)
            Circle().strokeBorder(
                task.isDone ? (isFocus ? .clear : theme.accent) : BernaColor.textTertiary, lineWidth: 1.5
            )
            if task.isDone {
                Image(systemName: "checkmark")
                    .font(BernaFont.caption.weight(.bold))
                    .foregroundStyle(isFocus ? BernaColor.textTertiary : theme.onAccent)
                    .transition(BernaTransition.statusIcon)
            }
        }
        .frame(width: PhoneMetrics.check, height: PhoneMetrics.check)
        .frame(width: BernaSize.icon, height: BernaSize.icon)
        // A finger-sized target around the tick; a tap on it ticks, a tap on the name edits.
        .contentShape(Rectangle().inset(by: -BernaSpacing.md))
        .onTapGesture { if !isEditing { tap(onTick: true) } }
        .accessibilityHidden(true)
    }
}

/// A swipe to the left uncovers "Delete", as in Reminders; a long swipe deletes at once. A swipe
/// to the right uncovers "Tomorrow"; a long swipe moves the task there at once (Nace, 2026-12-08).
private struct SwipeActions<Content: View>: View {
    let id: PlanTask.ID
    let isEnabled: Bool
    let onDelete: () -> Void
    let onTomorrow: () -> Void
    @ViewBuilder let content: Content

    @EnvironmentObject private var list: TodayList
    @Environment(\.bernaTheme) private var theme
    /// How far the row is pushed: to the left negative, to the right positive.
    @State private var offset: CGFloat = 0
    /// Where the row was when the swipe began.
    @State private var start: CGFloat?
    @State private var width: CGFloat = 0

    var body: some View {
        content
            .offset(x: offset)
            // Only while uncovered: a hidden button still takes taps through the row's edge.
            .background(alignment: .trailing) {
                if offset < 0 {
                Button(action: onDelete) {
                    Text("Delete")
                        .font(BernaFont.subheadlineStrong)
                        .foregroundStyle(BernaColor.danger)
                        .fixedSize()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(BernaColor.fill)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(width: -offset)
                .clipped()
                }
            }
            .background(alignment: .leading) {
                if offset > 0 {
                Button(action: onTomorrow) {
                    Text("Tomorrow")
                        .font(BernaFont.subheadlineStrong)
                        .foregroundStyle(theme.accentText)
                        .fixedSize()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(BernaColor.fill)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(width: offset)
                .clipped()
                }
            }
            .clipped()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .gesture(
                SwipePan(isEnabled: isEnabled) { translation in
                    let from = start ?? offset
                    start = from
                    offset = from + translation
                } onEnded: { velocity in
                    start = nil
                    if offset < -width * 0.6 {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = -width }
                        onDelete()
                    } else if offset > width * 0.6 {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = width }
                        onTomorrow()
                    } else if offset < -PhoneMetrics.deleteWidth / 2 || offset <= 0 && velocity < -500 {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = -PhoneMetrics.deleteWidth }
                        list.swipedID = id
                    } else if offset > PhoneMetrics.deleteWidth / 2 || offset >= 0 && velocity > 500 {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = PhoneMetrics.deleteWidth }
                        list.swipedID = id
                    } else {
                        withAnimation(phoneMotion(BernaMotion.fast)) { offset = 0 }
                        if list.swipedID == id { list.swipedID = nil }
                    }
                }
            )
            // Another row was swiped, or something else was tapped: this one closes.
            .onChange(of: list.swipedID) { _, swiped in
                if swiped != id, offset != 0 { withAnimation(phoneMotion(BernaMotion.fast)) { offset = 0 } }
            }
    }
}

/// A press and hold, and the finger's way from there. A UIKit recognizer: it leaves the list
/// free to scroll until the hold has begun, which a SwiftUI gesture did not.
private struct HoldPan: UIGestureRecognizerRepresentable {
    let isEnabled: Bool
    /// Where the hold began: its height in the list.
    let onBegan: (_ y: CGFloat) -> Void
    /// Where the finger is in the list.
    let onMoved: (_ y: CGFloat) -> Void
    /// `isDropped`: the finger was lifted, the press was not taken away.
    let onEnded: (_ isDropped: Bool) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let press = UILongPressGestureRecognizer()
        press.minimumPressDuration = 0.4
        return press
    }

    func updateUIGestureRecognizer(_ press: UILongPressGestureRecognizer, context: Context) {
        press.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ press: UILongPressGestureRecognizer, context: Context) {
        let point = context.converter.location(in: .named(TodayList.space))
        switch press.state {
        case .began: onBegan(point.y)
        case .changed: onMoved(point.y)
        case .ended: onEnded(true)
        case .cancelled, .failed: onEnded(false)
        default: break
        }
    }
}

/// A sideways drag that leaves up-and-down drags to the list's scrolling.
private struct SwipePan: UIGestureRecognizerRepresentable {
    let isEnabled: Bool
    let onChanged: (CGFloat) -> Void
    /// With the speed to the side, in points a second.
    let onEnded: (CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
        context.coordinator.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        case .changed: onChanged(pan.translation(in: pan.view).x)
        case .ended, .cancelled, .failed: onEnded(pan.velocity(in: pan.view).x)
        default: break
        }
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var isEnabled = true

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard isEnabled, let pan = recognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }
}

/// The last row of a group while its heading's "+" is open: a field for a new task. Return adds
/// the task and stays for the next one; the tick at the top of the screen adds it and closes the keyboard; the "x" in
/// the row cancels. Not shown in focus: the list is then only ticked off.
private struct AddTaskRow: View {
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

/// While the examples are there: one tap clears them (Nace, 2026-12-08). They also go by
/// themselves with the user's first own task or project.
private struct ExamplesRow: View {
    @EnvironmentObject private var store: DayStore
    @Environment(\.bernaTheme) private var theme

    var body: some View {
        HStack(spacing: BernaSpacing.sm) {
            Text("These are examples")
                .font(BernaFont.subheadline)
                .foregroundStyle(BernaColor.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Clear") {
                withAnimation(phoneMotion(BernaMotion.standard)) { store.clearExamples() }
            }
            .font(BernaFont.subheadlineStrong)
            .foregroundStyle(theme.accentText)
            .buttonStyle(.plain)
            .frame(minHeight: BernaSize.controlMedium)
            .contentShape(Rectangle())
            .accessibilityLabel("Clear examples")
        }
        .padding(.horizontal, BernaSpacing.lg)
    }
}

/// Sizes that belong to the phone screen, built from Berna tokens.
private enum PhoneMetrics {
    /// About a third smaller than before (Nace, 2026-12-07), so the phone on the desk shows more
    /// of the day; the frame also holds the orb grown for focus.
    static let orb = BernaSize.controlLarge * 3.5 * OrbView.focusGrowth
    /// Where the list's box starts under the orb: the list's top fade lies over the room the orb
    /// keeps around itself, so the heading starts just under the orb, also the orb grown for
    /// focus (Nace, 2026-12-07).
    static let band = orb - listFade - BernaSpacing.lg
    /// How long "Undo" stays after a tick or a delete.
    static let undoTime = Duration.seconds(4)
    /// The lock banner waits for the focus sequence to settle (`BernaMotion.calm`, 0.6 s).
    static let bannerDelay = BernaMotion.standardDuration * 2
    /// How long the list's fade is at the top and bottom edges.
    static let listFade = BernaSpacing.huge
    /// The tick box, one size in and out of focus.
    static let check = BernaSpacing.xl
    /// Where a row's text starts, past its tick.
    static let textInset = BernaSpacing.lg + BernaSize.icon + BernaSpacing.md
    /// The "Delete" and "Tomorrow" a swipe uncovers.
    static let deleteWidth = BernaSize.controlLarge + BernaSpacing.xxl
    /// The gap a field being typed in keeps above the keyboard: the list's fade while typing.
    static let typingGap = BernaSpacing.lg
}

/// What was just done, and "Undo", floating where the focus button is.
private struct UndoBar: View {
    let message: String
    let onUndo: () -> Void

    @Environment(\.bernaTheme) private var theme

    var body: some View {
        HStack(spacing: BernaSpacing.md) {
            Text(message)
                .font(BernaFont.subheadline)
                .foregroundStyle(BernaColor.textSecondary)
            Button("Undo", action: onUndo)
                .font(BernaFont.subheadlineStrong)
                .foregroundStyle(theme.accentText)
                .buttonStyle(.plain)
        }
        .padding(.horizontal, BernaSpacing.xl)
        .padding(.vertical, BernaSpacing.xs)
        .frame(minHeight: BernaSize.controlMedium)
        .bernaFloating(in: Capsule())
    }
}

/// At focus start, when apps lock: UndoBar's capsule without an action, above "End focus".
private struct LockBanner: View {
    static let text = "Other apps stay locked while you’re in focus."
    let onTap: () -> Void

    var body: some View {
        Text(Self.text)
            .font(BernaFont.subheadline)
            .foregroundStyle(BernaColor.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, BernaSpacing.xl)
            .padding(.vertical, BernaSpacing.xs)
            .frame(minHeight: BernaSize.controlMedium)
            .bernaFloating(in: Capsule())
            .onTapGesture(perform: onTap)
    }
}

/// What follows the finger while a task is dragged.
/// The lifted task: the row itself, floating over the list under the finger, as in Reminders.
private struct TodayDragPreview: View {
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
