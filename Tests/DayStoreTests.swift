import Foundation
import Testing
@testable import Worktide

@MainActor
struct DayStoreTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func settings() -> AppSettings {
        AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
    }

    private func store(fileURL: URL? = nil, settings: AppSettings? = nil, now: Date? = nil) -> DayStore {
        DayStore(settings: settings ?? self.settings(), fileURL: fileURL, now: now ?? self.now)
    }

    private func temporaryFile() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
    }

    @Test func aFirstLaunchShowsTheExamples() {
        let store = store()
        #expect(store.content.hasExamples)
        #expect(store.projects.count == 2)
        #expect(!store.dayTasks.isEmpty)
    }

    @Test func aNewDayBringsUnfinishedTasksAlongAndIsShown() {
        let store = store()
        store.clearExamples()
        store.addTask("Open", to: nil)
        store.addTask("Finished", to: nil)
        store.toggleDone(store.dayTasks[1].id)
        let yesterday = store.day

        store.startNewDay(now: now.addingTimeInterval(24 * 3600))

        #expect(store.day > yesterday)
        #expect(store.dayTasks.map(\.title) == ["Open"])
    }

    /// Data saved by the old Work / Personal version: everything shows in the one list.
    @Test func oldWorkAndPersonalDataLoadsIntoOneList() throws {
        let day = Calendar.current.startOfDay(for: now).timeIntervalSinceReferenceDate
        let work = "6B7E2C1A-0F00-4000-8000-000000000001"
        let personal = "53A8FA5B-B782-4F2D-BF8B-6B17B7765DAE"
        let json = """
        {"hasExamples": false,
         "projects": [
           {"id": "\(UUID())", "name": "Client", "profileID": "\(work)"},
           {"id": "F18873AE-5792-42A0-AC68-4441E8397639", "name": "Rolling loud", "profileID": "\(personal)"}],
         "tasks": [
           {"id": "\(UUID())", "title": "Brief", "isDone": false, "day": \(day), "duration": 1},
           {"id": "\(UUID())", "title": "Tickets", "isDone": false, "day": \(day), "duration": 1,
            "projectID": "F18873AE-5792-42A0-AC68-4441E8397639", "profileID": "\(personal)"}]}
        """
        let file = temporaryFile()
        try Data(json.utf8).write(to: file)

        let store = store(fileURL: file)
        #expect(store.projects.map(\.name) == ["Client", "Rolling loud"])
        #expect(store.dayTasks.map(\.title) == ["Brief", "Tickets"])
        #expect(store.projectName(of: store.dayTasks[1]) == "Rolling loud")
    }

    @Test func aPlanThatCannotBeReadIsKeptAside() throws {
        let file = temporaryFile()
        try Data("{ not a plan".utf8).write(to: file)
        let store = store(fileURL: file)
        #expect(store.content.hasExamples)
        let folder = file.deletingLastPathComponent()
        let aside = try FileManager.default.contentsOfDirectory(atPath: folder.path)
            .filter { $0.hasPrefix(file.deletingPathExtension().lastPathComponent + ".unreadable-") }
        #expect(aside.count == 1)
        let kept = try String(contentsOf: folder.appendingPathComponent(aside[0]), encoding: .utf8)
        #expect(kept == "{ not a plan")
    }

    @Test func theFirstOwnTaskOrProjectClearsTheExamples() {
        let store = store()
        let exampleProject = store.projects[1].id
        store.addTask("Mine", to: exampleProject)
        #expect(!store.content.hasExamples)
        #expect(store.projects.isEmpty)
        #expect(store.tasks.map(\.title) == ["Mine"])
        #expect(store.tasks[0].projectID == nil)

        let other = self.store()
        _ = other.addProject("Client", atTop: true)
        #expect(other.projects.map(\.name) == ["Client"])
        #expect(other.tasks.isEmpty)
    }

    @Test func moveUpAndDownPassOnlyProjectsOnScreen() {
        let store = store()
        store.clearExamples()
        let a = store.addProject("A"), b = store.addProject("B"), c = store.addProject("C")
        store.addTask("Done in B", to: b.id)
        store.toggleDone(store.tasks(in: b.id)[0].id)
        #expect(!store.isShown(b))
        // "Others" has no open task, so it is passed too.
        #expect(store.neighbourGroup(of: c.id, -1) == .some(a.id))
        store.moveGroup(c.id, to: a.id)
        #expect(store.projects.map(\.name) == ["C", "A", "B"])
        #expect(store.neighbourGroup(of: c.id, -1) == nil)
    }

    @Test func othersMovesAmongTheProjectsAndProjectsMovePastIt() {
        let store = store()
        store.clearExamples()
        let a = store.addProject("A"), b = store.addProject("B")
        store.addTask("Mine", to: nil)
        #expect(store.groupOrder == [nil, a.id, b.id])
        store.moveGroup(nil, to: store.neighbourGroup(of: nil, 1)!)
        #expect(store.groupOrder == [a.id, nil, b.id])
        #expect(store.othersPlace == 1)
        // A project right below "Others" moves past it; only the place of "Others" changes.
        store.moveGroup(b.id, to: store.neighbourGroup(of: b.id, -1)!)
        #expect(store.groupOrder == [a.id, b.id, nil])
        #expect(store.projects.map(\.id) == [a.id, b.id])
        // Dragging a project onto the first card puts it first.
        store.moveGroup(b.id, to: a.id)
        #expect(store.groupOrder == [b.id, a.id, nil])
    }

    @Test func theListShowsGroupsWithTasksLeftEmptyProjectsAndOthersWhileAddingToIt() {
        let store = store()
        store.clearExamples()
        let a = store.addProject("A"), b = store.addProject("B"), c = store.addProject("C")
        store.addTask("Open in A", to: a.id)
        store.addTask("Done in B", to: b.id)
        let done = store.tasks(in: b.id)[0].id
        store.toggleDone(done)
        // A has a task left, C has none today; B's are all done and "Others" is empty.
        #expect(store.shownGroups(addingToOthers: false) == [a.id, c.id])
        #expect(store.isShown(a) && !store.isShown(b) && store.isShown(c))
        // "Others" shows while its new-task field is open, at its place among the projects.
        #expect(store.shownGroups(addingToOthers: true) == [nil, a.id, c.id])
        // A task just ticked keeps its group on screen until it leaves the list.
        #expect(store.shownGroups(staying: [done], addingToOthers: false) == [a.id, b.id, c.id])
        // With a task of its own "Others" shows without the field, where it was moved to.
        store.addTask("On its own", to: nil)
        store.moveGroup(nil, to: b.id)
        #expect(store.shownGroups(addingToOthers: false) == [a.id, nil, c.id])
        // The arrow keys walk the same groups in the same order.
        #expect(store.listedTasks.filter { !$0.isDone }.map(\.title) == ["Open in A", "On its own"])
    }

    @Test func inFocusTheListShowsOnlyGroupsWithTasksLeft() {
        let store = store()
        store.clearExamples()
        let a = store.addProject("A"), b = store.addProject("B"), c = store.addProject("C")
        store.addTask("Open in A", to: a.id)
        store.addTask("Done in B", to: b.id)
        let done = store.tasks(in: b.id)[0].id
        store.toggleDone(done)
        store.startFocus(now: now)
        // No empty project, and no "Others" for its open field.
        #expect(store.shownGroups(addingToOthers: true) == [a.id])
        #expect(store.shownGroups(staying: [done], addingToOthers: false) == [a.id, b.id])
        store.endFocus()
        #expect(store.shownGroups(addingToOthers: true) == [nil, a.id, c.id])
    }

    @Test func inFocusTheActiveTasksGroupGoesFirst() {
        let (store, now) = today(at: 10.5)
        let a = store.addProject("A"), b = store.addProject("B"), c = store.addProject("C")
        store.addTask("A later", to: a.id, start: 14, duration: 1)
        store.addTask("B later", to: b.id, start: 15, duration: 1)
        let c1 = store.addTask("C now", to: c.id, start: 10, duration: 1)
        store.addTask("C later", to: c.id, start: 11, duration: 1)
        store.addTask("C later too", to: c.id, start: 12, duration: 1)
        store.addTask("Others early", to: nil, start: 8, duration: 1)
        // Every group has a task left, so focus shows them all in the user's order; C is not first.
        store.moveGroup(nil, to: c.id)
        let order = store.groupOrder
        #expect(order.first != c.id && order.first != nil && order.count == 4)
        // Out of focus there is no active task and the order is the user's.
        #expect(store.activeTask(at: 10.5) == nil)
        store.startFocus(now: now)
        let active = store.activeTask(at: 10.5)
        #expect(active?.id == c1)
        #expect(store.shownGroups(addingToOthers: false) == order)
        // The active task's project goes first, the others keep their order.
        #expect(store.shownGroups(addingToOthers: false, active: active) == [c.id] + order.filter { $0 != c.id })
        // An active task on its own puts "Others" first.
        let others = store.activeTask(at: 8.5)
        #expect(others?.projectID == nil && others?.title == "Others early")
        #expect(store.shownGroups(addingToOthers: false, active: others) == [nil] + order.filter { $0 != nil })
        // Nothing on now: the normal order.
        #expect(store.activeTask(at: 9.5) == nil)
        // A ticked task stays active until it leaves the list, then nothing is active.
        store.toggleDone(c1)
        #expect(store.activeTask(at: 10.5, staying: [c1])?.id == c1)
        #expect(store.activeTask(at: 10.5) == nil)
    }

    @Test func aProjectWithTasksOnlyOnOtherDaysShowsAsEmpty() {
        let store = store()
        store.clearExamples()
        let a = store.addProject("A")
        store.addTask("Today, done", to: a.id)
        store.toggleDone(store.tasks(in: a.id)[0].id)
        #expect(store.shownGroups(addingToOthers: false) == [])
        store.showDay(offsetBy: 1)
        #expect(store.shownGroups(addingToOthers: false) == [a.id])
    }

    @Test func moveUpAndDownPassOthersOnlyWhenItHasTasksLeft() {
        let store = store()
        store.clearExamples()
        let a = store.addProject("A"), b = store.addProject("B")
        store.addTask("On its own", to: nil)
        store.moveGroup(nil, to: a.id)
        #expect(store.groupOrder == [a.id, nil, b.id])
        #expect(store.neighbourGroup(of: b.id, -1) == .some(nil))
        store.toggleDone(store.tasks(in: nil)[0].id)
        #expect(store.neighbourGroup(of: b.id, -1) == .some(a.id))
        #expect(store.neighbourGroup(of: a.id, 1) == .some(b.id))
        #expect(store.neighbourGroup(of: b.id, 1) == nil)
    }

    @Test func theKeyboardSelectionFollowsOthersWhenItIsMovedDown() {
        let store = store()
        store.clearExamples()
        let a = store.addProject("A")
        store.addTask("On its own", to: nil)
        store.addTask("In A", to: a.id)
        store.moveGroup(nil, to: a.id)
        #expect(store.groupOrder == [a.id, nil])
        #expect(store.listedTasks.map(\.title) == ["In A", "On its own"])
        store.moveSelection(by: 1)
        #expect(store.task(store.selectedTaskID)?.title == "In A")
    }

    @Test func theOpenTaskFieldMovesToOthersWhenTheExamplesAreCleared() {
        let store = store()
        let exampleProject = store.projects[1].id
        store.adding = .task(exampleProject)
        store.addTask("Mine", to: exampleProject)
        #expect(store.adding == .task(nil))
    }

    @Test func undoOnThePhonePutsBackExactlyThatTask() {
        let store = store()
        store.clearExamples()
        store.addTask("A", to: nil, start: 10)
        store.addTask("B", to: nil)
        let a = store.tasks[0]
        store.moveTaskToNextDay(a.id)
        store.rename(store.tasks[1].id, to: "B2")
        store.putBack(a)
        #expect(store.dayTasks.map(\.title) == ["A", "B2"])
        #expect(store.dayTasks[0].start == 10)

        let index = store.taskIndex(a.id)!
        store.deleteTask(a.id)
        store.restoreTask(a, at: index)
        #expect(store.dayTasks.map(\.title) == ["A", "B2"])
    }

    @Test func aDoneTaskIsNoLongerSelectedNorSelectable() {
        let store = store()
        store.clearExamples()
        store.addTask("A", to: nil)
        store.addTask("B", to: nil)
        let a = store.tasks[0].id
        store.selectedTaskID = a
        store.toggleDone(a)
        #expect(store.selectedTaskID == nil)
        store.moveSelection(by: 1)
        #expect(store.task(store.selectedTaskID)?.title == "B")
        store.moveSelection(by: -1)
        #expect(store.task(store.selectedTaskID)?.title == "B")
    }

    @Test func changesAreSavedAndLoadedAgain() {
        let file = temporaryFile()
        let first = store(fileURL: file)
        first.clearExamples()
        let project = first.addProject("Client")
        first.addTask("Write brief", to: project.id)

        let second = store(fileURL: file)
        #expect(second.content == first.content)
        #expect(second.projects.map(\.name) == ["Client"])
        #expect(second.dayTasks.map(\.title) == ["Write brief"])
        #expect(!second.content.hasExamples)
    }

    @Test func everyChangeCanBeUndoneAndRedone() {
        let store = store()
        let undo = UndoManager()
        undo.groupsByEvent = false
        store.undoManager = undo
        let before = store.content
        let task = store.dayTasks[0]

        undo.beginUndoGrouping()
        store.deleteTask(task.id)
        undo.endUndoGrouping()
        #expect(store.task(task.id) == nil)

        undo.undo()
        #expect(store.content == before)

        undo.redo()
        #expect(store.task(task.id) == nil)
    }

    @Test func resizingIsOneStepToUndo() {
        let store = store()
        let undo = UndoManager()
        undo.groupsByEvent = false
        store.undoManager = undo
        let task = store.scheduled[0]
        let before = store.content

        store.resize(task.id, start: 9, duration: 1.5)
        store.resize(task.id, start: 9, duration: 2)
        undo.beginUndoGrouping()
        store.finishResizing(from: before)
        undo.endUndoGrouping()
        #expect(store.task(task.id)?.duration == 2)

        undo.undo()
        #expect(store.content == before)
    }

    @Test func unfinishedTasksOfEarlierDaysMoveToTodayWithoutTheirTime() {
        let file = temporaryFile()
        let yesterday = store(fileURL: file)
        yesterday.keepExamples()   // any change, so the file exists
        let open = yesterday.scheduled.first { !$0.isDone }!
        let done = yesterday.dayTasks.first(where: \.isDone)!

        let tomorrow = now.addingTimeInterval(24 * 3600)
        let today = store(fileURL: file, now: tomorrow)
        #expect(today.task(open.id)?.day == today.day)
        #expect(today.task(open.id)?.start == nil)
        #expect(today.task(done.id)?.day == yesterday.day)
        #expect(today.dayTasks.allSatisfy { !$0.isDone })
    }

    @Test func unfinishedTasksStayWhenTheSettingIsOff() {
        let file = temporaryFile()
        let settings = settings()
        settings.movesUnfinishedToToday = false
        let yesterday = store(fileURL: file, settings: settings)
        yesterday.keepExamples()   // any change, so the file exists

        let today = store(fileURL: file, settings: settings, now: now.addingTimeInterval(24 * 3600))
        #expect(today.dayTasks.isEmpty)
    }

    @Test func aTaskMovedToTheNextDayLeavesThisOne() {
        let store = store()
        let task = store.scheduled[0]
        store.moveTaskToNextDay(task.id)
        #expect(!store.dayTasks.contains { $0.id == task.id })

        store.showDay(offsetBy: 1)
        #expect(store.dayTasks.map(\.id) == [task.id])
        #expect(store.dayTasks[0].start == nil)
    }

    @Test func tasksCanBeReorderedAndMovedBetweenProjects() {
        let store = store()
        let first = store.projects[0], second = store.projects[1]
        let list = store.tasks(in: first.id)
        let (a, b) = (list[0], list[1])

        store.moveTask(b.id, before: a.id)
        #expect(Array(store.tasks(in: first.id).prefix(2)).map(\.id) == [b.id, a.id])

        store.moveTask(a.id, toEndOf: second.id)
        #expect(store.tasks(in: second.id).last?.id == a.id)
        #expect(!store.tasks(in: first.id).contains { $0.id == a.id })

        store.moveTask(a.id, toEndOf: nil)
        #expect(store.tasks(in: nil).map(\.id) == [a.id])
        #expect(store.task(a.id)?.projectID == nil)
    }

    @Test func projectsCanBeRenamedReorderedAndDeletedWithTheirTasks() {
        let store = store()
        let first = store.projects[0], second = store.projects[1]

        store.renameProject(first.id, to: "Renamed")
        #expect(store.projects[0].name == "Renamed")

        store.moveGroup(first.id, to: second.id)
        #expect(store.projects.map(\.id) == [second.id, first.id])
        store.moveGroup(first.id, to: first.id)   // onto itself: nothing happens
        #expect(store.projects.map(\.id) == [second.id, first.id])

        store.deleteProject(first.id)
        #expect(store.projects.map(\.id) == [second.id])
        #expect(store.tasks.allSatisfy { $0.projectID == second.id })
    }

    @Test func clearingTheExamplesLeavesAnEmptyPlan() {
        let store = store()
        store.clearExamples()
        #expect(store.content == DayStore.Content())
    }

    @Test func newTasksUseTheLengthFromSettings() {
        let settings = settings()
        settings.defaultTaskLength = 0.5
        let store = store(settings: settings)
        store.addTask("Short", to: store.projects[0].id)
        #expect(store.dayTasks.last?.duration == 0.5)
    }

    @Test func theKeyboardSelectionWalksTheListAndStopsAtItsEnds() {
        let store = store()
        let listed = store.listedTasks
        store.moveSelection(by: 1)
        #expect(store.selectedTaskID == listed.first?.id)
        store.moveSelection(by: -1)
        #expect(store.selectedTaskID == listed.first?.id)
        store.moveSelection(by: 1)
        #expect(store.selectedTaskID == listed[1].id)
    }

    @Test func newTaskGoesToTheSelectedTasksProject() {
        let store = store()
        store.selectedTaskID = store.tasks(in: store.projects[1].id)[0].id
        store.beginAddingTask()
        #expect(store.adding == .task(store.projects[1].id))

        store.clearExamples()
        store.beginAddingTask()
        #expect(store.adding == .task(nil))
    }

    @Test func aNewTaskCanGoAboveAnotherAndStraightOntoTheSchedule() {
        let store = store()
        store.clearExamples()
        store.addTask("First", to: nil)
        store.addTask("Third", to: nil)
        let third = store.dayTasks[1]

        store.addTask("Second", to: nil, before: third.id)
        #expect(store.tasks(in: nil).map(\.title) == ["First", "Second", "Third"])

        store.addTask("Timed", to: nil, start: 14, duration: 0.5)
        #expect(store.scheduled.map(\.title) == ["Timed"])
        #expect(store.scheduled[0].duration == 0.5)
    }

    @Test func tasksNeedNoProject() {
        let file = temporaryFile()
        let first = store(fileURL: file)
        first.clearExamples()
        first.addTask("On its own", to: nil)
        #expect(first.tasks(in: nil).map(\.title) == ["On its own"])
        #expect(first.listedTasks.map(\.title) == ["On its own"])
        #expect(first.projectName(of: first.dayTasks[0]) == nil)

        let second = store(fileURL: file)
        #expect(second.tasks(in: nil).map(\.title) == ["On its own"])
    }

    // MARK: Scheduling

    /// An empty plan on the real today (`isToday` asks the clock), and a moment `hour` hours into it.
    private func today(at hour: Double) -> (store: DayStore, now: Date) {
        let now = Calendar.current.startOfDay(for: .now).addingTimeInterval(hour * 3600)
        let store = store(now: now)
        store.clearExamples()
        return (store, now)
    }

    @Test func theNextFreeSlotStartsFromNowTodayAndFromTheMorningOnOtherDays() {
        let (store, now) = today(at: 10.25)
        #expect(store.nextFreeStart(duration: 1, now: now) == 10.5)
        store.addTask("Busy", to: nil, start: 10.5, duration: 1)
        #expect(store.nextFreeStart(duration: 1, now: now) == 11.5)
        // A shorter task has no room before it either: 10:30 is the first start from now.
        #expect(store.nextFreeStart(duration: 0.5, now: now) == 11.5)

        store.showDay(offsetBy: 1)
        #expect(store.nextFreeStart(duration: 1, now: now) == store.settings.hours.first)
    }

    @Test func addToScheduleGivesTheTaskTheNextFreeSlotAndKeepsItsLength() {
        let (store, now) = today(at: 9)
        let project = store.addProject("Client")
        store.addTask("Busy", to: nil, start: 9, duration: 1)
        let id = store.addTask("Long", to: project.id, duration: 2)
        store.scheduleInNextFreeSlot(id, now: now)
        #expect(store.task(id)?.start == 10)
        #expect(store.task(id)?.duration == 2)
        #expect(store.scheduled.map(\.title) == ["Busy", "Long"])

        // Off the schedule it stays in its project.
        store.unschedule(id)
        #expect(store.task(id)?.start == nil)
        #expect(store.tasks(in: project.id).map(\.id) == [id])
        #expect(store.scheduled.map(\.title) == ["Busy"])
    }

    @Test func aFullDayLeavesTheTaskOffTheSchedule() {
        let (store, now) = today(at: 8)
        let hours = store.settings.hours
        store.addTask("All day", to: nil, start: hours.first, duration: hours.last - hours.first)
        let id = store.addTask("No room", to: nil)
        #expect(store.nextFreeStart(duration: 1, now: now) == nil)
        store.scheduleInNextFreeSlot(id, now: now)
        #expect(store.task(id)?.start == nil)
    }

    @Test func lateInTheDayThereIsNoSlotLeftToday() {
        let (store, now) = today(at: 17.75)
        #expect(store.nextFreeStart(duration: 1, now: now) == nil)
        #expect(store.nextFreeStart(duration: 0.5, now: now) == nil)
    }

    @Test func aTaskDroppedOnTheScheduleSnapsToTheHalfHourInsideTheDay() {
        let (store, _) = today(at: 9)
        let id = store.addTask("Dropped", to: nil, duration: 1)
        store.schedule(id, atHour: 9.2)
        #expect(store.task(id)?.start == 9)
        store.schedule(id, atHour: 9.3)
        #expect(store.task(id)?.start == 9.5)
        // Not past the end of the day, nor before its start.
        store.schedule(id, atHour: 23)
        #expect(store.task(id)?.start == store.settings.hours.last - 1)
        store.schedule(id, atHour: 2)
        #expect(store.task(id)?.start == store.settings.hours.first)
    }

    @Test func theScheduleIsInOrderOfTimeAndWidensForATaskOutsideTheChosenHours() {
        let (store, _) = today(at: 9)
        store.addTask("Afternoon", to: nil, start: 14, duration: 1)
        store.addTask("Morning", to: nil, start: 9, duration: 1)
        store.addTask("No time", to: nil)
        #expect(store.scheduled.map(\.title) == ["Morning", "Afternoon"])
        #expect(store.hours == store.settings.hours)

        store.addTask("Early", to: nil, start: 6.5, duration: 1)
        store.addTask("Late", to: nil, start: 19, duration: 1.5)
        #expect(store.hours == DayHours(first: 6, last: 21))
        // A drop lands anywhere in the hours on screen.
        let id = store.addTask("Dropped", to: nil, duration: 1)
        store.schedule(id, atHour: 6.1)
        #expect(store.task(id)?.start == 6)
    }

    @Test func theScheduleShowsOnlyTheDayOnScreen() {
        let (store, _) = today(at: 9)
        store.addTask("Today", to: nil, start: 9, duration: 1)
        store.showDay(offsetBy: 1)
        store.addTask("Tomorrow", to: nil, start: 11, duration: 1)
        #expect(store.scheduled.map(\.title) == ["Tomorrow"])
        #expect(!store.isToday)
        // Tomorrow's 11:00 is not busy today.
        store.showDay(offsetBy: -1)
        #expect(store.isToday)
        #expect(store.scheduled.map(\.title) == ["Today"])
    }

    @Test func aTaskMovedToTodayLosesItsTimeAndItsSelection() {
        let (store, now) = today(at: 9)
        store.showDay(offsetBy: 1)
        let id = store.addTask("Tomorrow", to: nil, start: 11, duration: 1)
        store.selectedTaskID = id
        store.moveTaskToToday(id, now: now)
        #expect(store.dayTasks.isEmpty)
        #expect(store.selectedTaskID == nil)
        store.showToday(now: now)
        #expect(store.dayTasks.map(\.id) == [id])
        #expect(store.task(id)?.start == nil)
    }

    @Test func doneTasksOfEarlierDaysStayOnTheirDay() {
        let file = temporaryFile()
        defer { try? FileManager.default.removeItem(at: file) }
        let yesterday = store(fileURL: file)
        yesterday.clearExamples()
        let done = yesterday.addTask("Done", to: nil, start: 9, duration: 1)
        yesterday.toggleDone(done)
        let open = yesterday.addTask("Open", to: nil, start: 10, duration: 1)

        let today = store(fileURL: file, now: now.addingTimeInterval(24 * 3600))
        #expect(today.dayTasks.map(\.id) == [open])
        #expect(today.task(open)?.start == nil)
        #expect(today.task(done)?.day == yesterday.day)
        #expect(today.task(done)?.start == 9)
    }

    @Test func aTaskPutBackAfterItsProjectWasDeletedGoesToOthers() {
        let (store, _) = today(at: 9)
        let project = store.addProject("Client")
        let id = store.addTask("In the project", to: project.id)
        let task = store.task(id)!, index = store.taskIndex(id)!
        store.deleteTask(id)
        store.deleteProject(project.id)

        store.restoreTask(task, at: index)
        #expect(store.tasks(in: nil).map(\.id) == [id])
        // Put back twice it is still there once.
        store.restoreTask(task, at: index)
        #expect(store.tasks.count == 1)
    }

    @Test func nothingIsListedWhileThePlanIsLoading() {
        let (store, _) = today(at: 9)
        let project = store.addProject("Client")
        store.addTask("Timed", to: project.id, start: 9, duration: 1)
        store.isLoading = true
        #expect(store.dayTasks.isEmpty)
        #expect(store.scheduled.isEmpty)
        #expect(store.listedTasks.isEmpty)
        store.isLoading = false
        #expect(store.scheduled.count == 1)
    }

    @Test func theTestDayHasOneTaskOnNowAndTheRestLater() {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: now)
        let at1040 = calendar.date(bySettingHour: 10, minute: 40, second: 0, of: now)!
        let content = DayStore.testDay(day: day, now: at1040)
        let hour = 10 + 40.0 / 60
        let onNow = content.tasks.filter { !$0.isDone && $0.start! <= hour && hour < $0.start! + $0.duration }
        #expect(onNow.count == 1)
        // The project of the task on now has three tasks today: that one and two later.
        let project = onNow.first?.projectID
        let inProject = content.tasks.filter { $0.projectID == project }
        #expect(project != nil && inProject.count == 3)
        #expect(inProject.allSatisfy { !$0.isDone && $0.start! >= onNow[0].start! })
        #expect(content.tasks.filter(\PlanTask.isDone).count == 1)
        #expect(content.tasks.allSatisfy { $0.start != nil && $0.day == day })
        #expect(content.projects.map(\Project.name) == ["Devleet", "Personal", "Vilintra"])

        let late = calendar.date(bySettingHour: 22, minute: 10, second: 0, of: now)!
        #expect(DayStore.testDay(day: day, now: late).tasks.allSatisfy { $0.start! + $0.duration <= 24 })
    }
}

@MainActor
@Suite struct SyncTests {
    private func store() -> DayStore {
        let store = DayStore(
            settings: AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!), fileURL: nil
        )
        store.clearExamples()
        return store
    }

    @Test func differenceNamesWhatChangedMovedAndWentAway() {
        let store = store()
        store.addTask("A", to: nil)
        store.addTask("B", to: nil)
        store.addTask("C", to: nil)
        let before = store.content
        let (a, b, c) = (before.tasks[0].id, before.tasks[1].id, before.tasks[2].id)

        store.rename(b, to: "B2")
        #expect(DayStore.Content.difference(from: before, to: store.content).saved == [b])

        store.deleteTask(a)
        let difference = DayStore.Content.difference(from: before, to: store.content)
        // B and C moved up one place, so they are saved again with their new place.
        #expect(Set(difference.saved) == [b, c])
        #expect(difference.deleted == [a])
    }

    @Test func remoteChangesMergeIntoTheList() {
        let store = store()
        store.addTask("A", to: nil)
        store.addTask("B", to: nil)
        let (a, b) = (store.tasks[0], store.tasks[1])

        var remote = DayStore.Remote()
        var done = b
        done.isDone = true
        remote.tasks = [(done, 1), (PlanTask(projectID: nil, title: "New first", day: store.day), -1)]
        remote.deleted = [a.id]
        store.apply(remote)

        #expect(store.tasks.map(\.title) == ["New first", "B"])
        #expect(store.tasks[1].isDone)
    }

    @Test func remoteFocusStartsAndEndsFocus() {
        let store = store()
        var remote = DayStore.Remote()
        remote.focusStart = .some(Date(timeIntervalSince1970: 100))
        store.apply(remote)
        #expect(store.isFocusing)

        remote.focusStart = .some(nil)
        store.apply(remote)
        #expect(!store.isFocusing)

        // No word about focus leaves it alone.
        store.startFocus()
        store.apply(DayStore.Remote())
        #expect(store.isFocusing)
    }

    @Test func everyFocusChangeIsToldAlsoFromTheOtherDevice() {
        let store = store()
        var told: [Bool] = []
        store.onFocusChange = { told.append($0) }
        store.startFocus()
        store.endFocus()
        var remote = DayStore.Remote()
        remote.focusStart = .some(Date(timeIntervalSince1970: 100))
        store.apply(remote)
        remote.focusStart = .some(nil)
        store.apply(remote)
        #expect(told == [true, false, true, false])
    }

    @Test func onlyAFocusStartedMomentsAgoIsFresh() {
        let store = store()
        let start = Date(timeIntervalSince1970: 1_000)
        #expect(!store.focusIsFresh(at: start))
        store.startFocus(now: start)
        #expect(store.focusIsFresh(at: start.addingTimeInterval(5)))
        // Focus already on for hours, as from a launch or the first fetch.
        #expect(!store.focusIsFresh(at: start.addingTimeInterval(3 * 3600)))
    }

    @Test func aPlanFromICloudReplacesTheExamples() {
        let store = DayStore(
            settings: AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!), fileURL: nil
        )
        let fromICloud = PlanTask(projectID: nil, title: "Real task", day: store.day)
        var remote = DayStore.Remote()
        remote.tasks = [(fromICloud, 0)]
        store.apply(remote)
        store.keepOnly([fromICloud.id])

        #expect(store.tasks.map(\.title) == ["Real task"])
        #expect(store.projects.isEmpty)
        #expect(!store.content.hasExamples)
    }

}
