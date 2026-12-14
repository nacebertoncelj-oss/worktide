import Foundation

/// Projects and tasks, and the day on screen. Saved to a file after every change; every change
/// can be undone. A first launch starts with example data that explains the app.
@MainActor
final class DayStore: ObservableObject {
    /// Everything that is saved and undone together.
    struct Content: Codable, Equatable {
        var projects: [Project] = []
        /// In the user's own order, across all days.
        var tasks: [PlanTask] = []
        /// The example data is still there, so the window offers to clear it.
        var hasExamples = false
    }

    enum Adding: Equatable {
        case project
        /// A new task in this project (`nil`: a task on its own).
        case task(Project.ID?)
    }

    @Published private(set) var content: Content
    /// Start of the day on screen.
    @Published private(set) var day: Date
    /// When focus was started; `nil` outside focus. Not part of `content`, so undo leaves it alone.
    @Published private(set) var focusStart: Date? {
        didSet {
            settings.defaults.set(focusStart, forKey: "focusStart")
            onFocusChange?(isFocusing)
        }
    }
    /// How many projects sit above "Others", the tasks without a project. Synced like focus, and
    /// not part of `content` either, so undo leaves it alone.
    @Published private(set) var othersPlace: Int {
        didSet { settings.defaults.set(othersPlace, forKey: "othersPlace") }
    }
    /// Told of every change of focus, here or from the other device, also with no view on screen:
    /// the phone's app lock follows it.
    var onFocusChange: ((Bool) -> Void)?

    /// What arrived from the other device.
    struct Remote {
        /// Changed or new, each with its place in the other device's list.
        var tasks: [(task: PlanTask, order: Double)] = []
        var projects: [(project: Project, order: Double)] = []
        var deleted: Set<UUID> = []
        /// `nil`: focus did not change; `.some(nil)`: focus ended.
        var focusStart: Date??
        var othersPlace: Int?
    }

    /// A fresh install is asking iCloud whether a plan already exists. The window shows
    /// skeletons meanwhile, so the examples do not flash before that plan.
    @Published var isLoading = false

    /// Sends this device's changes to iCloud; owned by the app. Once it is there it hears of
    /// what changed before it: the tasks that launch moved to today.
    weak var sync: CloudSync? {
        didSet { if sync != nil { save() } }
    }
    /// The content as iCloud last heard of it from this device.
    private var syncedContent = Content()

    // What the window is doing right now; not saved.
    /// The task the keyboard acts on.
    @Published var selectedTaskID: PlanTask.ID?
    /// The task or project whose name is being edited in the list.
    @Published var editingTaskID: PlanTask.ID?
    @Published var editingProjectID: Project.ID?
    /// The open "new project" or "new task" field.
    @Published var adding: Adding?
    /// The task being dragged, so the schedule and the list can show where it would land.
    @Published var draggedTaskID: PlanTask.ID?
    /// Ticked tasks that stay in the list a moment before they leave (Mac; the phone has its own).
    @Published var leavingTaskIDs: Set<PlanTask.ID> = []

    /// The window's undo manager; the Edit menu's Undo and Redo work through it.
    var undoManager: UndoManager?

    let settings: AppSettings
    private let fileURL: URL?
    private let calendar = Calendar.current

    /// - Parameter fileURL: Where the data lives; `nil` keeps it in memory only.
    init(settings: AppSettings, fileURL: URL?, now: Date = .now) {
        self.settings = settings
        self.fileURL = fileURL
        let today = Calendar.current.startOfDay(for: now)
        day = today
        focusStart = settings.defaults.object(forKey: "focusStart") as? Date
        othersPlace = settings.defaults.integer(forKey: "othersPlace")
        if let fileURL, let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode(Content.self, from: data) {
            content = saved
        } else {
            // A plan this version cannot read is kept aside, not written over with the examples.
            if let fileURL, FileManager.default.fileExists(atPath: fileURL.path) {
                let aside = fileURL.deletingPathExtension()
                    .appendingPathExtension("unreadable-\(Int(now.timeIntervalSince1970)).json")
                try? FileManager.default.moveItem(at: fileURL, to: aside)
            }
            content = Self.example(day: today)
        }
        syncedContent = content
        moveUnfinishedToToday(now: now)
    }

    /// `Application Support/Worktide/worktide.json`. Debug builds sync with the development iCloud,
    /// so they keep their data and sync files in `Worktide-Debug`, apart from TestFlight's.
    static var defaultFileURL: URL? {
        #if DEBUG
        let name = "Worktide-Debug"
        #else
        let name = "Worktide"
        #endif
        guard let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent(name, isDirectory: true) else { return nil }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("worktide.json")
    }

    // MARK: Reading

    var projects: [Project] { content.projects }
    /// Every task, of every day.
    var tasks: [PlanTask] { content.tasks }
    var isToday: Bool { calendar.isDateInToday(day) }

    /// Every task of the day on screen. None while loading: the examples may be about to go.
    var dayTasks: [PlanTask] { isLoading ? [] : tasks.filter { $0.day == day } }

    /// The day's scheduled tasks, by start time.
    var scheduled: [PlanTask] {
        dayTasks.filter { $0.start != nil }.sorted { ($0.start ?? 0) < ($1.start ?? 0) }
    }

    var doneCount: Int { dayTasks.filter(\.isDone).count }

    /// The hours the schedule draws: the ones chosen in Settings, widened to fit every task.
    var hours: DayHours { DayPlan.visibleHours(settings.hours, tasks: scheduled) }

    /// The day's tasks of one project, or with `nil` the ones outside any project.
    func tasks(in projectID: Project.ID?) -> [PlanTask] {
        DayPlan.listOrder(dayTasks.filter { $0.projectID == projectID })
    }

    /// The day's tasks as the list shows them, top to bottom, group by group (`groupOrder`).
    var listedTasks: [PlanTask] { groupOrder.flatMap { tasks(in: $0) } }

    func task(_ id: PlanTask.ID?) -> PlanTask? {
        tasks.first { $0.id == id }
    }

    func projectName(of task: PlanTask) -> String? {
        projects.first { $0.id == task.projectID }?.name
    }

    // MARK: Tasks

    func toggleDone(_ id: PlanTask.ID) {
        let isDone = task(id)?.isDone ?? false
        change(isDone ? "Mark as Not Done" : "Mark as Done") { $0[id]?.isDone.toggle() }
        // A done task leaves the list: it stays selected no longer.
        if !isDone, selectedTaskID == id { selectedTaskID = nil }
    }

    func rename(_ id: PlanTask.ID, to title: String) {
        change("Rename Task") { $0[id]?.title = title }
    }

    /// The next free start for a task of `duration` hours: from now on today, from the morning
    /// on other days. `nil` when the day is full.
    func nextFreeStart(duration: Double, now: Date = .now) -> Double? {
        let earliest = isToday ? now.timeIntervalSince(day) / 3600 : settings.hours.first
        return DayPlan.freeSlot(duration: duration, among: scheduled, earliest: earliest, in: settings.hours)
    }

    /// Gives the task the next free slot.
    func scheduleInNextFreeSlot(_ id: PlanTask.ID, now: Date = .now) {
        guard let task = task(id), let start = nextFreeStart(duration: task.duration, now: now) else { return }
        change("Add to Schedule") { $0[id]?.start = start }
    }

    /// Puts the task where it was dropped on the schedule.
    func schedule(_ id: PlanTask.ID, atHour hour: Double) {
        guard let task = task(id) else { return }
        let start = DayPlan.snappedStart(hour, duration: task.duration, in: hours)
        change("Move Task") { $0[id]?.start = start }
    }

    /// A start (`nil`: off the schedule) and a length given as they are, not dropped on the schedule.
    func setTime(_ id: PlanTask.ID, start: Double?, duration: Double) {
        change("Move Task") {
            $0[id]?.start = start
            $0[id]?.duration = duration
        }
    }

    /// Takes the task off the schedule; it stays in its project.
    func unschedule(_ id: PlanTask.ID) {
        change("Remove from Schedule") { $0[id]?.start = nil }
    }

    /// A new start and length while an edge of the task's box is being dragged. The whole drag is
    /// one step to undo: take `content` before it starts and pass it to `finishResizing`.
    func resize(_ id: PlanTask.ID, start: Double, duration: Double) {
        content[id]?.start = start
        content[id]?.duration = duration
    }

    func finishResizing(from before: Content) {
        guard content != before else { return }
        registerUndo(restoring: before, name: "Resize Task")
        save()
    }

    /// The task as it was before a change ("Undo" on the phone after "Tomorrow").
    func putBack(_ task: PlanTask) {
        change("Undo Move") { $0[task.id] = task }
    }

    /// Where the task stands in the whole list, for putting it back after a delete.
    func taskIndex(_ id: PlanTask.ID) -> Int? {
        content.tasks.firstIndex { $0.id == id }
    }

    func deleteTask(_ id: PlanTask.ID) {
        change("Delete Task") { $0.tasks.removeAll { $0.id == id } }
        if selectedTaskID == id { selectedTaskID = nil }
    }

    /// Adds a task to a project, or with `nil` on its own. It goes just above `target` when one
    /// is given, else to the end of the list; `start` puts it on the schedule at once. It belongs
    /// to the day on screen unless another `day` is given.
    @discardableResult
    func addTask(
        _ title: String, to projectID: Project.ID?, before target: PlanTask.ID? = nil,
        start: Double? = nil, duration: Double? = nil, day: Date? = nil
    ) -> PlanTask.ID {
        let task = PlanTask(
            projectID: projectID, title: title, day: day ?? self.day,
            start: start, duration: duration ?? settings.defaultTaskLength
        )
        change("Add Task") { content in
            var task = task
            // The first task of the user's own clears the examples (Nace, 2026-12-08), so they
            // never mix with the user's plan, and iCloud's first answer cannot take it away.
            if content.hasExamples {
                content = Content()
                task.projectID = nil
            }
            let index = content.tasks.firstIndex { $0.id == target } ?? content.tasks.endIndex
            content.tasks.insert(task, at: index)
        }
        // The examples took their projects along; an open field in one of them moves to "Others".
        if case .task(let id?) = adding, !projects.contains(where: { $0.id == id }) {
            adding = .task(nil)
        }
        return task.id
    }

    /// Puts a deleted task back where it was ("Undo" on the phone).
    func restoreTask(_ task: PlanTask, at index: Int) {
        change("Undo Delete") { content in
            guard !content.tasks.contains(where: { $0.id == task.id }) else { return }
            var task = task
            if let projectID = task.projectID, !content.projects.contains(where: { $0.id == projectID }) {
                task.projectID = nil
            }
            content.tasks.insert(task, at: min(index, content.tasks.count))
        }
    }

    /// Reordering in the list: the task goes just above `target`, into its project (or out of any).
    func moveTask(_ id: PlanTask.ID, before target: PlanTask.ID) {
        guard id != target, var task = task(id), let targetTask = self.task(target) else { return }
        task.projectID = targetTask.projectID
        change("Reorder Task") { content in
            content.tasks.removeAll { $0.id == id }
            let index = content.tasks.firstIndex { $0.id == target } ?? content.tasks.endIndex
            content.tasks.insert(task, at: index)
        }
    }

    /// The task goes to the end of `projectID`'s list; `nil` takes it out of any project.
    func moveTask(_ id: PlanTask.ID, toEndOf projectID: Project.ID?) {
        guard var task = task(id) else { return }
        task.projectID = projectID
        change("Reorder Task") { content in
            content.tasks.removeAll { $0.id == id }
            content.tasks.append(task)
        }
    }

    /// Moves the task to another day. It loses its time: that day has its own schedule.
    func moveTask(_ id: PlanTask.ID, toDay newDay: Date, name: String) {
        change(name) {
            $0[id]?.day = newDay
            $0[id]?.start = nil
        }
        if selectedTaskID == id { selectedTaskID = nil }
    }

    func moveTaskToNextDay(_ id: PlanTask.ID) {
        guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { return }
        moveTask(id, toDay: next, name: "Move to Next Day")
    }

    func moveTaskToToday(_ id: PlanTask.ID, now: Date = .now) {
        moveTask(id, toDay: calendar.startOfDay(for: now), name: "Move to Today")
    }

    /// Unfinished tasks of earlier days come along to today, without their old time. Runs by
    /// itself at launch and when a new day starts; it is not a step to undo.
    func moveUnfinishedToToday(now: Date = .now) {
        guard settings.movesUnfinishedToToday else { return }
        let today = calendar.startOfDay(for: now)
        var moved = content
        for index in moved.tasks.indices where moved.tasks[index].day < today && !moved.tasks[index].isDone {
            moved.tasks[index].day = today
            moved.tasks[index].start = nil
        }
        guard moved != content else { return }
        content = moved
        // An undo after this would put back the old days as well.
        undoManager?.removeAllActions()
        save()
    }

    /// A new day has begun while the app was open (midnight, or waking up after it): the
    /// unfinished tasks come along and the app shows the new day (Nace, 2026-11-17).
    func startNewDay(now: Date = .now) {
        moveUnfinishedToToday(now: now)
        showToday(now: now)
    }

    // MARK: Focus

    var isFocusing: Bool { focusStart != nil }

    /// Focus started moments ago, not long before: so the phone tells of locked apps when focus
    /// begins, not for a focus that was already on (at launch, or from the first fetch).
    func focusIsFresh(at now: Date = .now) -> Bool {
        guard let focusStart else { return false }
        return now.timeIntervalSince(focusStart) < Self.freshFocus
    }

    /// Long enough for a start on the other device to arrive by push.
    static let freshFocus: TimeInterval = 60

    func startFocus(now: Date = .now) {
        guard !isFocusing else { return }
        focusStart = now
        #if DEBUG
        // App Store screenshots: the orb shows 42 minutes of focus.
        if CommandLine.arguments.contains("-demo") { focusStart = now.addingTimeInterval(-42 * 60) }
        #endif
        sync?.stateChanged()
    }

    func endFocus() {
        guard isFocusing else { return }
        focusStart = nil
        sync?.stateChanged()
    }

    // MARK: The other device

    /// Takes in what the other device changed. Not a step to undo, and earlier steps are
    /// dropped: undoing them would bring back a plan the other device has moved on from.
    func apply(_ remote: Remote) {
        if let focus = remote.focusStart, focus != focusStart { focusStart = focus }
        if let place = remote.othersPlace, place != othersPlace { othersPlace = place }

        var taskOrder: [UUID: Double] = [:]
        for (index, task) in content.tasks.enumerated() { taskOrder[task.id] = Double(index) }
        var tasks = content.tasks.filter { !remote.deleted.contains($0.id) }
        for (task, order) in remote.tasks {
            if let index = tasks.firstIndex(where: { $0.id == task.id }) { tasks[index] = task } else { tasks.append(task) }
            taskOrder[task.id] = order
        }
        var projectOrder: [UUID: Double] = [:]
        for (index, project) in content.projects.enumerated() { projectOrder[project.id] = Double(index) }
        var projects = content.projects.filter { !remote.deleted.contains($0.id) }
        for (project, order) in remote.projects {
            if let index = projects.firstIndex(where: { $0.id == project.id }) { projects[index] = project } else { projects.append(project) }
            projectOrder[project.id] = order
        }

        var changed = content
        changed.tasks = Self.sorted(tasks, by: taskOrder)
        changed.projects = Self.sorted(projects, by: projectOrder)
        guard changed != content else { return }
        content = changed
        syncedContent = changed
        undoManager?.removeAllActions()
        write()
        if selectedTaskID.map({ id in !content.tasks.contains { $0.id == id } }) == true { selectedTaskID = nil }
        // The other device may still hold an unfinished task on an earlier day: it comes along
        // to today here too, and iCloud hears of it. Not from inside iCloud's own call.
        Task { moveUnfinishedToToday() }
    }

    /// By the given places; items in the same place keep the order they had.
    private static func sorted<Item: Identifiable>(_ items: [Item], by order: [UUID: Double]) -> [Item] where Item.ID == UUID {
        items.enumerated()
            .sorted { (order[$0.element.id] ?? 0, $0.offset) < (order[$1.element.id] ?? 0, $1.offset) }
            .map(\.element)
    }

    /// A fresh install met a plan in iCloud: only that plan stays, the examples go.
    func keepOnly(_ ids: Set<UUID>) {
        content.tasks.removeAll { !ids.contains($0.id) }
        content.projects.removeAll { !ids.contains($0.id) }
        content.hasExamples = false
        syncedContent = content
        undoManager?.removeAllActions()
        write()
    }

    // MARK: Projects

    @discardableResult
    /// `atTop`: first in the list (the phone), else last.
    func addProject(_ name: String, atTop: Bool = false) -> Project {
        let project = Project(name: name)
        change("Add Project") { content in
            // The user's own first project clears the examples, as a first task does.
            if content.hasExamples { content = Content() }
            atTop ? content.projects.insert(project, at: 0) : content.projects.append(project)
        }
        return project
    }

    /// A project the list shows: one with tasks left today, or with no task today (ready for new
    /// ones). One whose tasks are all done leaves the list.
    func isShown(_ project: Project) -> Bool {
        showsGroup(project.id, inFocus: false)
    }

    /// The one rule for whether the list shows a group (a project, or "Others" as `nil`). A group
    /// with tasks left shows; `staying` are ticked tasks that have not left the list yet. Outside
    /// focus a project with no task today shows too, and "Others" while its new-task field is open.
    func showsGroup(
        _ group: Project.ID?, inFocus: Bool, staying: Set<PlanTask.ID> = [], addingToOthers: Bool = false
    ) -> Bool {
        let tasks = tasks(in: group)
        if tasks.contains(where: { !$0.isDone || staying.contains($0.id) }) { return true }
        guard !inFocus else { return false }
        return group == nil ? addingToOthers : tasks.isEmpty
    }

    /// The groups the list shows now, top to bottom (`groupOrder`, `showsGroup`).
    func shownGroups(staying: Set<PlanTask.ID> = [], addingToOthers: Bool) -> [Project.ID?] {
        groupOrder.filter {
            showsGroup($0, inFocus: isFocusing, staying: staying, addingToOthers: addingToOthers)
        }
    }

    func renameProject(_ id: Project.ID, to name: String) {
        change("Rename Project") { content in
            guard let index = content.projects.firstIndex(where: { $0.id == id }) else { return }
            content.projects[index].name = name
        }
    }

    /// Deletes the project with all its tasks, on every day.
    func deleteProject(_ id: Project.ID) {
        change("Delete Project") { content in
            content.projects.removeAll { $0.id == id }
            content.tasks.removeAll { $0.projectID == id }
        }
    }

    /// Moves the project one place up (−1) or down (+1).
    /// The groups of the list in order: the projects, with "Others" (`nil`) before the project at
    /// `othersPlace`.
    var groupOrder: [Project.ID?] {
        var order: [Project.ID?] = projects.map(\.id)
        order.insert(nil, at: min(othersPlace, projects.count))
        return order
    }

    /// Puts a group (a project, or "Others" as `nil`) where `target` is, by dragging or by
    /// Move Up and Down. Projects not on screen (all done) keep their place among the others.
    func moveGroup(_ group: Project.ID?, to target: Project.ID?) {
        var order = groupOrder
        guard group != target, let from = order.firstIndex(of: group), let to = order.firstIndex(of: target) else { return }
        order.remove(at: from)
        order.insert(group, at: to)
        let projectIDs = order.compactMap { $0 }
        if projectIDs != projects.map(\.id) {
            change("Reorder Project") { content in
                content.projects.sort { projectIDs.firstIndex(of: $0.id)! < projectIDs.firstIndex(of: $1.id)! }
            }
        }
        let place = order.firstIndex(of: nil)!
        if place != othersPlace {
            othersPlace = place
            sync?.stateChanged()
        }
    }

    /// The group on screen next to `group` (a project the list shows, or "Others" with tasks
    /// left), to move past with Move Up (-1) or Move Down (1); `nil` when there is none that way.
    func neighbourGroup(of group: Project.ID?, _ direction: Int) -> Project.ID?? {
        let order = groupOrder
        guard let index = order.firstIndex(of: group) else { return nil }
        var other = index + direction
        while order.indices.contains(other) {
            if showsGroup(order[other], inFocus: false) { return .some(order[other]) }
            other += direction
        }
        return nil
    }

    func taskCount(in id: Project.ID?) -> Int {
        tasks.filter { $0.projectID == id }.count
    }

    // MARK: Examples

    /// Removes the example projects and tasks, to start with an empty plan.
    func clearExamples() {
        change("Clear Examples") { $0 = Content() }
        selectedTaskID = nil
    }

    /// Keeps the examples but stops offering to clear them.
    func keepExamples() {
        content.hasExamples = false
        save()
    }

    // MARK: Days and selection

    func showDay(offsetBy days: Int) {
        day = calendar.date(byAdding: .day, value: days, to: day) ?? day
        selectedTaskID = nil
    }

    func showToday(now: Date = .now) {
        day = calendar.startOfDay(for: now)
        selectedTaskID = nil
    }

    /// Selects the task below (+1) or above (−1) the selected one in the list.
    func moveSelection(by offset: Int) {
        // Only what the list shows: done tasks have left it.
        let listed = listedTasks.filter { !$0.isDone }
        guard !listed.isEmpty else { return }
        guard let index = listed.firstIndex(where: { $0.id == selectedTaskID }) else {
            selectedTaskID = (offset > 0 ? listed.first : listed.last)?.id
            return
        }
        selectedTaskID = listed[min(max(index + offset, 0), listed.count - 1)].id
    }

    /// Opens the "new task" field beside the selected task: in its project, or outside any
    /// project when nothing is selected.
    func beginAddingTask() {
        adding = .task(task(selectedTaskID)?.projectID)
    }

    // MARK: Saving and undo

    /// Applies one user action: saves it and makes it a step to undo.
    private func change(_ name: String, _ action: (inout Content) -> Void) {
        let before = content
        action(&content)
        guard content != before else { return }
        registerUndo(restoring: before, name: name)
        save()
    }

    private func registerUndo(restoring before: Content, name: String) {
        undoManager?.registerUndo(withTarget: self) { store in
            MainActor.assumeIsolated {
                let current = store.content
                store.content = before
                store.registerUndo(restoring: current, name: name)
                store.save()
            }
        }
        undoManager?.setActionName(name)
    }

    /// Writes the file and tells iCloud what changed.
    private func save() {
        write()
        guard let sync else { return }
        sync.contentChanged(from: syncedContent, to: content)
        syncedContent = content
    }

    private func write() {
        guard let fileURL, let data = try? JSONEncoder().encode(content) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: Example data

    /// The time the day's marks are drawn at. App Store screenshots (`-demo`, DEBUG only): always 10:15.
    static func markTime(_ date: Date) -> Date {
        #if DEBUG
        if CommandLine.arguments.contains("-demo") {
            return Calendar.current.date(bySettingHour: 10, minute: 15, second: 0, of: date) ?? date
        }
        #endif
        return date
    }

    /// A first day whose tasks say what you can do with them.
    #if DEBUG
    /// App Store screenshots only (`-demo`): a believable day instead of the user's plan.
    func showDemo() { content = Self.demo(day: day) }

    private static func demo(day: Date) -> Content {
        let website = Project(name: "Website relaunch"), report = Project(name: "Quarterly report"), studio = Project(name: "Studio")
        let tasks = [
            PlanTask(projectID: nil, title: "Reply to Maya about Friday", day: day),
            PlanTask(projectID: nil, title: "Book the train to Vienna", day: day),
            PlanTask(projectID: website.id, title: "Review the pricing page", day: day, start: 9.75, duration: 1),
            PlanTask(projectID: website.id, title: "Send the preview to the client", day: day, start: 11, duration: 0.5),
            PlanTask(projectID: website.id, title: "Fix the footer links", isDone: true, day: day, start: 8.5, duration: 0.5),
            PlanTask(projectID: report.id, title: "Pull the numbers from finance", day: day, start: 13.5, duration: 1),
            PlanTask(projectID: report.id, title: "Charts for slide 4", day: day),
            PlanTask(projectID: report.id, title: "Book the meeting room", isDone: true, day: day),
            PlanTask(projectID: studio.id, title: "Order a new desk lamp", day: day),
        ]
        return Content(projects: [website, report, studio], tasks: tasks)
    }
    #endif

    static func example(day: Date) -> Content {
        let start = Project(name: "Start here")
        let client = Project(name: "Example project")
        #if os(macOS)
        let hints = [
            PlanTask(projectID: start.id, title: "Right-click me and choose Add to Schedule", day: day),
            PlanTask(projectID: start.id, title: "Or drag me onto the schedule", day: day, duration: 0.5),
            PlanTask(projectID: start.id, title: "Double-click me to rename", day: day),
        ]
        #else
        // The phone's rows are edited by tapping and swiping, which needs no hint in the examples.
        let hints: [PlanTask] = []
        #endif
        let tasks = [
            PlanTask(projectID: start.id, title: "Tick me: the orb moves one stage", day: day, start: 9, duration: 1),
        ] + hints + [
            PlanTask(projectID: start.id, title: "Finished tasks rest at the bottom", isDone: true, day: day, start: 8, duration: 0.5),
            PlanTask(projectID: client.id, title: "Homepage wireframe", day: day, start: 10.5, duration: 1.5),
            PlanTask(projectID: client.id, title: "Send preview link", day: day, start: 13.5, duration: 0.5),
            PlanTask(projectID: client.id, title: "Proposal outline", day: day),
        ]
        return Content(projects: [start, client], tasks: tasks, hasExamples: true)
    }
}

extension DayStore.Content {
    /// The projects and tasks to save again and to delete, to get from `old` to `new`. An item
    /// that only moved in its list is saved too: its place is part of it.
    static func difference(from old: Self, to new: Self) -> (saved: [UUID], deleted: [UUID]) {
        var saved: [UUID] = []
        let oldTasks = Dictionary(uniqueKeysWithValues: old.tasks.enumerated().map { ($1.id, ($0, $1)) })
        for (index, task) in new.tasks.enumerated() where oldTasks[task.id].map({ $0 == (index, task) }) != true {
            saved.append(task.id)
        }
        let oldProjects = Dictionary(uniqueKeysWithValues: old.projects.enumerated().map { ($1.id, ($0, $1)) })
        for (index, project) in new.projects.enumerated() where oldProjects[project.id].map({ $0 == (index, project) }) != true {
            saved.append(project.id)
        }
        let kept = Set(new.tasks.map(\.id) + new.projects.map(\.id))
        let deleted = (old.tasks.map(\.id) + old.projects.map(\.id)).filter { !kept.contains($0) }
        return (saved, deleted)
    }

    /// The task with this id, for changing it in place.
    subscript(id: PlanTask.ID) -> PlanTask? {
        get { tasks.first { $0.id == id } }
        set {
            guard let newValue, let index = tasks.firstIndex(where: { $0.id == id }) else { return }
            tasks[index] = newValue
        }
    }
}
