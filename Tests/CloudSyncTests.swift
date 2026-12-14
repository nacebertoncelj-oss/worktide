import CloudKit
import Foundation
import Testing
@testable import Worktide

/// The parts of sync that need no iCloud: what a record holds, how a fetched record is read,
/// what is sent, and how the other device's changes merge into the plan.
@MainActor
struct CloudSyncTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    private func store() -> DayStore {
        let store = DayStore(
            settings: AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!), fileURL: nil
        )
        store.clearExamples()
        return store
    }

    private func record(_ type: String, _ id: UUID) -> CKRecord {
        CKRecord(recordType: type, recordID: CloudSync.recordID(id))
    }

    // MARK: Records

    @Test func aTaskSurvivesTheTripThroughItsRecord() {
        let task = PlanTask(
            projectID: UUID(), title: "Write the report", isDone: true, day: day, start: 9.5, duration: 1.5
        )
        let record = record("Task", task.id)
        CloudSync.write(task, order: 3, to: record)

        var remote = DayStore.Remote()
        CloudSync.read(record, into: &remote, stateIsPending: false)
        #expect(remote.tasks.count == 1)
        #expect(remote.tasks.first?.task == task)
        #expect(remote.tasks.first?.order == 3)
        #expect(remote.projects.isEmpty && remote.deleted.isEmpty && remote.focusStart == nil)
    }

    @Test func anUnscheduledTaskOnItsOwnHasNoStartAndNoProjectInItsRecord() {
        let task = PlanTask(projectID: nil, title: "On its own", day: day)
        let record = record("Task", task.id)
        // The record held a time and a project before; both must go.
        record["start"] = 9.0
        record["projectID"] = UUID().uuidString
        CloudSync.write(task, order: 0, to: record)
        #expect(record["start"] == nil)
        #expect(record["projectID"] == nil)

        var remote = DayStore.Remote()
        CloudSync.read(record, into: &remote, stateIsPending: false)
        #expect(remote.tasks.first?.task == task)
    }

    @Test func aTaskRecordKeepsItsFieldNames() {
        let project = UUID()
        let task = PlanTask(projectID: project, title: "T", isDone: true, day: day, start: 14, duration: 0.5)
        let record = record("Task", task.id)
        CloudSync.write(task, order: 2, to: record)
        // The names are the CloudKit schema in production: a renamed field is refused there.
        #expect(Set(record.allKeys()) == ["title", "isDone", "day", "start", "duration", "projectID", "order"])
        #expect(record["title"] as? String == "T")
        #expect(record["isDone"] as? Bool == true)
        #expect(record["day"] as? Date == day)
        #expect(record["start"] as? Double == 14)
        #expect(record["duration"] as? Double == 0.5)
        #expect(record["projectID"] as? String == project.uuidString)
        #expect(record["order"] as? Double == 2)
        #expect(record.recordID.recordName == task.id.uuidString)
        #expect(record.recordID.zoneID.zoneName == "Worktide")
    }

    @Test func aProjectSurvivesTheTripThroughItsRecord() {
        let project = Project(name: "Client")
        let record = record("Project", project.id)
        CloudSync.write(project, order: 1, to: record)
        #expect(Set(record.allKeys()) == ["name", "order"])

        var remote = DayStore.Remote()
        CloudSync.read(record, into: &remote, stateIsPending: false)
        #expect(remote.projects.first?.project == project)
        #expect(remote.projects.first?.order == 1)
        #expect(remote.tasks.isEmpty)
    }

    @Test func theStateRecordCarriesFocusAndThePlaceOfOthers() {
        let start = Date(timeIntervalSince1970: 500)
        let record = CKRecord(recordType: "State", recordID: CloudSync.stateID)
        CloudSync.write(focusStart: start, othersPlace: 2, to: record)
        #expect(Set(record.allKeys()) == ["focusStart", "othersPlace"])
        #expect(CloudSync.stateID.recordName == "state")

        var remote = DayStore.Remote()
        CloudSync.read(record, into: &remote, stateIsPending: false)
        #expect(remote.focusStart == .some(start))
        #expect(remote.othersPlace == 2)

        // Focus ended: the field is gone, and that is read as "ended", not as "no news".
        CloudSync.write(focusStart: nil, othersPlace: 0, to: record)
        #expect(record["focusStart"] == nil)
        remote = DayStore.Remote()
        CloudSync.read(record, into: &remote, stateIsPending: false)
        #expect(remote.focusStart == .some(nil))
        #expect(remote.othersPlace == 0)
    }

    @Test func aStateChangeNotSentYetWinsOverWhatICloudHolds() {
        let record = CKRecord(recordType: "State", recordID: CloudSync.stateID)
        CloudSync.write(focusStart: Date(timeIntervalSince1970: 500), othersPlace: 2, to: record)
        var remote = DayStore.Remote()
        CloudSync.read(record, into: &remote, stateIsPending: true)
        #expect(remote.focusStart == nil)
        #expect(remote.othersPlace == nil)
    }

    @Test func aRecordWithMissingFieldsIsReadWithDefaults() {
        let id = UUID()
        let record = record("Task", id)
        record["day"] = day
        var remote = DayStore.Remote()
        CloudSync.read(record, into: &remote, stateIsPending: false)
        #expect(remote.tasks.first?.task == PlanTask(id: id, projectID: nil, title: "", isDone: false, day: day, start: nil, duration: 1))
        #expect(remote.tasks.first?.order == 0)

        let projectID = UUID()
        CloudSync.read(self.record("Project", projectID), into: &remote, stateIsPending: false)
        #expect(remote.projects.first?.project == Project(id: projectID, name: ""))
        #expect(remote.projects.first?.order == 0)
    }

    @Test func aRecordThatCannotBeReadIsLeftOut() {
        var remote = DayStore.Remote()
        // A task without its day.
        CloudSync.read(record("Task", UUID()), into: &remote, stateIsPending: false)
        // Names that are no ids.
        let zone = CloudSync.stateID.zoneID
        let badTask = CKRecord(recordType: "Task", recordID: CKRecord.ID(recordName: "not-an-id", zoneID: zone))
        badTask["day"] = day
        CloudSync.read(badTask, into: &remote, stateIsPending: false)
        CloudSync.read(
            CKRecord(recordType: "Project", recordID: CKRecord.ID(recordName: "not-an-id", zoneID: zone)),
            into: &remote, stateIsPending: false
        )
        // A kind of record this version does not know.
        CloudSync.read(record("Goal", UUID()), into: &remote, stateIsPending: false)
        #expect(remote.tasks.isEmpty && remote.projects.isEmpty)
        #expect(remote.focusStart == nil && remote.othersPlace == nil)
    }

    // MARK: What gets sent

    @Test func onlyWhatChangedIsSent() {
        let store = store()
        let project = store.addProject("Client")
        store.addTask("A", to: project.id)
        store.addTask("B", to: project.id)
        store.addTask("C", to: nil)
        let (a, b, c) = (store.tasks[0], store.tasks[1], store.tasks[2])
        let before = store.content

        store.rename(b.id, to: "B, renamed")
        #expect(CloudSync.changes(from: before, to: store.content) == [.saveRecord(CloudSync.recordID(b.id))])

        // A new task above the others: it and the ones that moved down are saved, each with its place.
        let renamed = store.content
        let new = store.addTask("New", to: nil, before: a.id)
        #expect(CloudSync.changes(from: renamed, to: store.content)
            == [new, a.id, b.id, c.id].map { CKSyncEngine.PendingRecordZoneChange.saveRecord(CloudSync.recordID($0)) })

        #expect(CloudSync.changes(from: store.content, to: store.content).isEmpty)
    }

    @Test func aDeletedProjectDeletesItsRecordAndItsTasksRecords() {
        let store = store()
        let project = store.addProject("Client")
        store.addTask("In the project", to: project.id)
        store.addTask("On its own", to: nil)
        let inProject = store.tasks[0]
        let before = store.content

        store.deleteProject(project.id)
        let changes = CloudSync.changes(from: before, to: store.content)
        // The task on its own moved up one place, so it is saved again.
        #expect(Set(changes) == [
            .saveRecord(CloudSync.recordID(store.tasks[0].id)),
            .deleteRecord(CloudSync.recordID(inProject.id)),
            .deleteRecord(CloudSync.recordID(project.id)),
        ])
    }

    @Test func theFirstUploadSendsEverythingButWhatICloudJustBrought() {
        let store = store()
        let project = store.addProject("Client")
        store.addTask("Mine", to: project.id)
        store.addTask("From iCloud", to: nil)
        let (mine, fetched) = (store.tasks[0], store.tasks[1])

        let all = CloudSync.firstUpload(of: store.content, except: [])
        #expect(all == [
            .saveRecord(CloudSync.recordID(project.id)),
            .saveRecord(CloudSync.recordID(mine.id)),
            .saveRecord(CloudSync.recordID(fetched.id)),
            .saveRecord(CloudSync.stateID),
        ])

        let rest = CloudSync.firstUpload(of: store.content, except: [fetched.id.uuidString, "state"])
        #expect(rest == [.saveRecord(CloudSync.recordID(project.id)), .saveRecord(CloudSync.recordID(mine.id))])
    }

    // MARK: Merging what the other device changed

    @Test func theLaterVersionOfATaskToArriveReplacesThisOne() {
        let store = store()
        store.addTask("Mine", to: nil, start: 9, duration: 1)
        var theirs = store.tasks[0]
        theirs.title = "Theirs"
        theirs.start = nil
        theirs.duration = 2

        var remote = DayStore.Remote()
        remote.tasks = [(theirs, 0)]
        store.apply(remote)
        #expect(store.tasks == [theirs])
    }

    @Test func remoteProjectsTakeTheirPlacesAndTiesKeepTheirOrder() {
        let store = store()
        let a = store.addProject("A"), b = store.addProject("B")
        var renamed = b
        renamed.name = "B, renamed"
        let c = Project(name: "C")

        var remote = DayStore.Remote()
        // C arrives at A's place: A was there first and stays ahead of it.
        remote.projects = [(renamed, -1), (c, 0)]
        store.apply(remote)
        #expect(store.projects == [renamed, a, c])
    }

    @Test func aRemoteDeleteTakesAProjectAndTheSelectionWithIt() {
        let store = store()
        let project = store.addProject("Client")
        store.addTask("In the project", to: project.id)
        store.addTask("Stays", to: nil)
        let gone = store.tasks[0]
        store.selectedTaskID = gone.id

        var remote = DayStore.Remote()
        remote.deleted = [project.id, gone.id]
        store.apply(remote)
        #expect(store.projects.isEmpty)
        #expect(store.tasks.map(\.title) == ["Stays"])
        #expect(store.selectedTaskID == nil)
    }

    @Test func aRemoteChangeDropsTheStepsToUndo() {
        let store = store()
        let undo = UndoManager()
        undo.groupsByEvent = false
        store.undoManager = undo
        undo.beginUndoGrouping()
        store.addTask("Mine", to: nil)
        undo.endUndoGrouping()
        #expect(undo.canUndo)

        var remote = DayStore.Remote()
        remote.tasks = [(PlanTask(projectID: nil, title: "Theirs", day: store.day), 5)]
        store.apply(remote)
        #expect(!undo.canUndo)
        #expect(store.tasks.map(\.title) == ["Mine", "Theirs"])
    }

    @Test func remoteNewsThatChangesNothingKeepsTheStepsToUndo() {
        let store = store()
        let undo = UndoManager()
        undo.groupsByEvent = false
        store.undoManager = undo
        undo.beginUndoGrouping()
        store.addTask("Mine", to: nil)
        undo.endUndoGrouping()

        // This device's own change coming back from iCloud.
        var remote = DayStore.Remote()
        remote.tasks = [(store.tasks[0], 0)]
        store.apply(remote)
        #expect(undo.canUndo)
    }

    @Test func thePlaceOfOthersComesFromTheOtherDevice() {
        let store = store()
        let a = store.addProject("A"), b = store.addProject("B")
        var remote = DayStore.Remote()
        remote.othersPlace = 1
        store.apply(remote)
        #expect(store.groupOrder == [a.id, nil, b.id])
        // No word about it leaves it alone.
        store.apply(DayStore.Remote())
        #expect(store.othersPlace == 1)
    }

    @Test func aPlanFromICloudKeepsItsProjectsWhenTheExamplesGo() {
        let store = DayStore(
            settings: AppSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!), fileURL: nil
        )
        #expect(store.content.hasExamples)
        let project = Project(name: "Real project")
        let task = PlanTask(projectID: project.id, title: "Real task", day: store.day)
        var remote = DayStore.Remote()
        remote.projects = [(project, 0)]
        remote.tasks = [(task, 0)]
        store.apply(remote)
        store.keepOnly([project.id, task.id])
        #expect(store.projects == [project])
        #expect(store.tasks == [task])
        #expect(!store.content.hasExamples)
    }
}
