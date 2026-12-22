import BernaDesignSystem
import SwiftUI

/// The phone's one screen: the orb and the day's tasks by project, to tick off and to edit.
///
/// In focus the screen steps back for the orb: it goes black, the orb grows and comes alive, the
/// list loses its card and its details, the heading shows how long focus has run, and the list
/// can only be ticked off: nothing is added, renamed, moved or deleted (Nace, 2026-12-07).
struct TodayView: View {
    @EnvironmentObject private var store: DayStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var list = TodayList()
    /// The keyboard is up.
    @State private var isTyping = false
    @EnvironmentObject private var shield: FocusShield
    /// "Other apps stay locked while you’re in focus." is shown; a new id each time focus starts.
    @State private var lockBanner: UUID?
    /// How focus shows the task scheduled now; chosen in Tweaks.
    @AppStorage("focusHighlight") private var highlight: FocusHighlight = .hero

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
        let hour = hour(of: date)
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

    private func hour(of date: Date) -> Double {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return Double(parts.hour ?? 0) + Double(parts.minute ?? 0) / 60
    }

    /// In focus, the task scheduled at `date`; one just ticked stays until it leaves the list.
    private func currentTask(at date: Date) -> PlanTask? {
        guard store.isFocusing, store.isToday else { return nil }
        let hour = hour(of: date)
        return store.scheduled.first { task in
            guard let start = task.start, start <= hour, hour < start + task.duration else { return false }
            return !task.isDone || list.leaving.contains(task.id)
        }
    }

    private func projectName(of task: PlanTask) -> String {
        store.projects.first { $0.id == task.projectID }?.name ?? "Others"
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
        // Tweaks: how focus shows the task scheduled now (Nace, 2026-12-22). Only in focus, where
        // the "+" is not.
        .overlay(alignment: .bottomTrailing) {
            if !isTyping, store.isFocusing {
                TweaksConsole {
                    TweakSection("Focus highlight") {
                        BernaChipPicker(selection: $highlight, options: FocusHighlight.allCases, horizontalInset: 0) { $0.title }
                    }
                    #if DEBUG
                    // A scheduled day around now, to try focus on the phone alone (Debug only).
                    TweakSection("Test data") {
                        Button("Load test day") { store.loadTestDay() }
                            .buttonStyle(BernaButtonStyle(.outline, size: .small))
                    }
                    #endif
                }
                .padding(.horizontal, BernaSpacing.lg)
                .padding(.bottom, BernaSpacing.sm)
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
            let date = DayStore.markTime(context.date)
            let marks = timeMarks(at: date)
            let current = currentTask(at: date)
            // Options A and C take the task scheduled now out of its project's list.
            let lifted = highlight == .inPlace ? nil : current
            let groups = shownGroups.filter { group in
                lifted == nil || list.adding == group || openTasks(in: group).contains { $0.id != lifted?.id }
            }
            VStack(alignment: .leading, spacing: store.isFocusing ? BernaSpacing.lg : BernaSpacing.xl) {
                if let lifted {
                    let tick = { list.toggle(lifted, in: store) }
                    if highlight == .hero {
                        FocusHeroCard(task: lifted, projectName: projectName(of: lifted), onTick: tick)
                            .padding(.bottom, BernaSpacing.sm)
                    } else {
                        FocusTimerTitle(task: lifted, projectName: projectName(of: lifted), onTick: tick)
                        if !groups.isEmpty {
                            Text("Up next")
                                .font(BernaFont.subheadlineStrong)
                                .foregroundStyle(BernaColor.textSecondary)
                                .padding(.leading, BernaSpacing.lg)
                                .accessibilityAddTraits(.isHeader)
                        }
                    }
                }
                ForEach(Array(groups.enumerated()), id: \.element) { index, group in
                    groupCard(group, marks: marks, current: current?.id, lifted: lifted?.id)
                        .animation(cardMotion(index), value: store.isFocusing)
                        // Projects with nothing left to do leave with the editing things.
                        .transition(.opacity.animation(controlsMotion))
                }
            }
        }
    }

    private var own: TaskGroup { TaskGroup(projectID: nil) }

    /// The groups on screen, in the store's order (synced, so the Mac shows the same): "Others"
    /// among the projects. A task just ticked still counts until it leaves the list.
    private var shownGroups: [TaskGroup] {
        store.shownGroups(staying: list.leaving, addingToOthers: list.adding == own)
            .map { TaskGroup(projectID: $0) }
    }

    /// A group's tasks, and its "Add task" row where there is one.
    @ViewBuilder
    private func rows(
        of group: TaskGroup, marks: [PlanTask.ID: TimeMark], current: PlanTask.ID?, lifted: PlanTask.ID?
    ) -> some View {
        ForEach(openTasks(in: group).filter { $0.id != lifted }) { task in
            // Where a dragged task would land, the rows make room for it, as in Reminders.
            if list.target == .before(task.id) { dragGap }
            TodayTaskRow(
                task: task,
                mark: marks[task.id],
                isCurrent: highlight == .inPlace && task.id == current,
                isCompact: store.isFocusing && highlight == .timer
            )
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
    private func groupCard(
        _ group: TaskGroup, marks: [PlanTask.ID: TimeMark], current: PlanTask.ID?, lifted: PlanTask.ID?
    ) -> some View {
        VStack(alignment: .leading, spacing: BernaSpacing.xs) {
            // "Others" too has a heading, quiet, as in Reminders (Nace, 2026-12-10).
            ProjectHeading(project: project(of: group), group: group)
                .padding(.leading, BernaSpacing.lg)
                .padding(.trailing, BernaSpacing.sm)
            GlassList(surface: store.isFocusing ? .outline : .glass) { rows(of: group, marks: marks, current: current, lifted: lifted) }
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
