import Foundation
import Testing
@testable import Worktide

@MainActor
struct ClaudeCommandsTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// An empty plan on the day of `now`.
    private func store() -> DayStore {
        let store = DayStore(
            settings: AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!), fileURL: nil, now: now)
        store.clearExamples()
        return store
    }

    private func ask(_ store: DayStore, _ json: String) -> ClaudeReply {
        store.answer(try! JSONDecoder().decode(ClaudeRequest.self, from: Data(json.utf8)), now: now)
    }

    @Test func addsATaskToAProjectByNameAtATime() {
        let store = store()
        store.addProject("Vilintra")

        let reply = ask(store, #"{"action":"add_task","title":" Review ","project":"vilintra","start":"09:30","minutes":90}"#)

        #expect(reply.error == nil)
        #expect(reply.tasks == [.init(id: store.tasks[0].id, title: "Review", project: "Vilintra", done: false, start: "09:30", minutes: 90)])
        #expect(store.tasks[0].start == 9.5)
        #expect(store.tasks[0].duration == 1.5)
    }

    @Test func addsATaskToAnotherDayWithoutChangingTheDayOnScreen() {
        let store = store()
        let shown = store.day

        let reply = ask(store, #"{"action":"add_task","title":"Later","day":"2030-01-15"}"#)

        #expect(reply.day == "2030-01-15")
        #expect(reply.tasks?.map(\.title) == ["Later"])
        #expect(store.day == shown)
        #expect(store.dayTasks.isEmpty)
    }

    @Test func updatesATask() {
        let store = store()
        let project = store.addProject("Sumi")
        let id = store.addTask("Old", to: nil, start: 9)

        let reply = ask(store, #"{"action":"update_task","task":"\#(id)","title":"New","project":"Sumi","start":"14:00","minutes":30,"done":true}"#)

        #expect(reply.error == nil)
        #expect(store.task(id) == PlanTask(id: id, projectID: project.id, title: "New", isDone: true, day: store.day, start: 14, duration: 0.5))
    }

    @Test func takesATaskOffTheScheduleAndOutOfItsProject() {
        let store = store()
        let project = store.addProject("Sumi")
        let id = store.addTask("Task", to: project.id, start: 9)

        _ = ask(store, #"{"action":"update_task","task":"\#(id)","project":"","start":""}"#)

        #expect(store.task(id)?.projectID == nil)
        #expect(store.task(id)?.start == nil)
    }

    @Test func movingATaskToAnotherDayDropsItsTime() {
        let store = store()
        let id = store.addTask("Task", to: nil, start: 9)

        let reply = ask(store, #"{"action":"update_task","task":"\#(id)","day":"2030-01-15"}"#)

        #expect(reply.day == "2030-01-15")
        #expect(reply.tasks?.first?.start == nil)
    }

    @Test func deletesATaskAndAProject() {
        let store = store()
        let project = store.addProject("Sumi")
        store.addTask("In project", to: project.id)
        let id = store.addTask("Alone", to: nil)

        _ = ask(store, #"{"action":"delete_task","task":"\#(id)"}"#)
        #expect(store.tasks.map(\.title) == ["In project"])

        _ = ask(store, #"{"action":"delete_project","project":"\#(project.id)"}"#)
        #expect(store.tasks.isEmpty)
        #expect(store.projects.isEmpty)
    }

    @Test func addsAndRenamesAProject() {
        let store = store()

        _ = ask(store, #"{"action":"add_project","name":"Estilia"}"#)
        let reply = ask(store, #"{"action":"rename_project","project":"Estilia","name":"Estilia 2"}"#)

        #expect(reply.projects?.map(\.name) == ["Estilia 2"])
    }

    @Test func saysWhatIsWrong() {
        let store = store()

        #expect(ask(store, #"{"action":"add_task","title":"  "}"#).error == "The title is missing.")
        #expect(ask(store, #"{"action":"add_task","title":"A","project":"Nope"}"#).error == "There is no project “Nope”.")
        #expect(ask(store, #"{"action":"add_task","title":"A","start":"25:00"}"#).error == "“25:00” is not a time like 09:30.")
        #expect(ask(store, #"{"action":"plan","day":"tomorrow"}"#).error == "“tomorrow” is not a day like 2026-12-14.")
        #expect(ask(store, #"{"action":"delete_task","task":"\#(UUID())"}"#).error == "There is no task with that id.")
        #expect(store.tasks.isEmpty)
    }

    @Test func inFocusTasksCanOnlyBeAddedAndTicked() {
        let store = store()
        let id = store.addTask("Task", to: nil)

        #expect(ask(store, #"{"action":"start_focus"}"#).focusing == true)

        #expect(ask(store, #"{"action":"delete_task","task":"\#(id)"}"#).error != nil)
        #expect(ask(store, #"{"action":"update_task","task":"\#(id)","title":"Other"}"#).error != nil)
        #expect(ask(store, #"{"action":"update_task","task":"\#(id)","done":true}"#).tasks?.first?.done == true)
        #expect(ask(store, #"{"action":"add_task","title":"More"}"#).error == nil)
        #expect(store.tasks.map(\.title) == ["Task", "More"])
    }
}
