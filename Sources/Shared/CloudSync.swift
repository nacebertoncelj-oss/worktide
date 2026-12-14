import CloudKit
import Foundation
import os

/// Keeps `DayStore` the same on the Mac and the phone, through the user's private iCloud database.
/// Every project and every task is its own record, so a change on one device never overwrites a
/// different change made on the other. Focus is one more record, shared the same way.
///
/// When both devices change the same task before they sync, the later one to arrive wins.
@MainActor
final class CloudSync {
    static let containerID = "iCloud.com.nacebertoncelj.worktide"

    private static let zoneID = CKRecordZone.ID(zoneName: "Worktide")
    static let stateID = CKRecord.ID(recordName: "state", zoneID: zoneID)

    /// The longest the window shows skeletons while a fresh install waits for iCloud.
    private static let loadingLimit: Duration = .seconds(8)
    private static let log = Logger(subsystem: "com.nacebertoncelj.worktide", category: "sync")

    private enum RecordType {
        static let task = "Task"
        static let project = "Project"
        static let state = "State"
    }

    /// What must survive a relaunch.
    private struct Saved: Codable {
        var engine: CKSyncEngine.State.Serialization?
        /// CloudKit's own bookkeeping of each record, by record name; needed to change it later.
        var systemFields: [String: Data] = [:]
        /// This device has sent what it had before it first met iCloud.
        var didFirstUpload = false
    }

    private unowned let store: DayStore
    private let fileURL: URL
    private var saved: Saved
    private var engine: CKSyncEngine!
    /// What iCloud brought before the first upload: those need no upload, and they replace the examples.
    private var fetchedBeforeFirstUpload: Set<String> = []
    private var isFirstUploadRunning = false

    /// - Parameter fileURL: Where the sync bookkeeping lives, beside the data.
    init(store: DayStore, fileURL: URL) {
        self.store = store
        self.fileURL = fileURL
        saved = (try? Data(contentsOf: fileURL)).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved()

        let database = CKContainer(identifier: Self.containerID).privateCloudDatabase
        engine = CKSyncEngine(.init(database: database, stateSerialization: saved.engine, delegate: self))
        if saved.engine == nil {
            engine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: Self.zoneID))])
        }
        firstUploadIfNeeded()
        // A fallback for a push that does not arrive: while the app runs, it asks iCloud for
        // news every minute (QA 2026-12-08: the Mac missed a change from the phone until relaunch).
        Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.fetchInterval)
                self?.fetchNow()
            }
        }
    }

    /// How often the app asks iCloud for news by itself, in case a push is missed.
    private static let fetchInterval: Duration = .seconds(60)

    /// Asks iCloud for what changed elsewhere: when the app comes to the front, and every minute.
    func fetchNow() {
        guard saved.didFirstUpload else { return }
        Task { try? await engine.fetchChanges() }
    }

    /// Sync for the app's own store, beside its data file. None while the tests host the app.
    static func make(for store: DayStore) -> CloudSync? {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
              let fileURL = DayStore.defaultFileURL?.deletingLastPathComponent().appendingPathComponent("sync.json")
        else { return nil }
        return CloudSync(store: store, fileURL: fileURL)
    }

    // MARK: Changes made on this device

    func contentChanged(from old: DayStore.Content, to new: DayStore.Content) {
        guard saved.didFirstUpload else { return }
        engine.state.add(pendingRecordZoneChanges: Self.changes(from: old, to: new))
    }

    /// What iCloud must hear of to get from `old` to `new`: the records to save and to delete.
    static func changes(from old: DayStore.Content, to new: DayStore.Content) -> [CKSyncEngine.PendingRecordZoneChange] {
        let difference = DayStore.Content.difference(from: old, to: new)
        return difference.saved.map { .saveRecord(Self.recordID($0)) }
            + difference.deleted.map { .deleteRecord(Self.recordID($0)) }
    }

    /// Focus or the place of "Others" changed: both go in the one state record.
    func stateChanged() {
        guard saved.didFirstUpload else { return }
        engine.state.add(pendingRecordZoneChanges: [.saveRecord(Self.stateID)])
    }

    // MARK: First meeting with iCloud

    /// Fetches first, then sends what this device had. If iCloud already holds a plan, the
    /// examples of a fresh install give way to it.
    private func firstUploadIfNeeded() {
        guard !saved.didFirstUpload, !isFirstUploadRunning else { return }
        isFirstUploadRunning = true
        if store.content.hasExamples {
            store.isLoading = true
            // Without an answer the examples show after a while: the app must not wait on the network.
            Task {
                try? await Task.sleep(for: Self.loadingLimit)
                store.isLoading = false
            }
        }
        // Detached: the engine must not be awaited from inside one of its own callbacks.
        Task.detached { await self.firstUpload() }
    }

    private func firstUpload() async {
        defer {
            isFirstUploadRunning = false
            store.isLoading = false
        }
        do {
            try await engine.fetchChanges()
        } catch {
            // No account, no network: the next launch or sign-in tries again.
            Self.log.error("First fetch failed: \(error)")
            return
        }
        guard !saved.didFirstUpload else { return }
        let fetchedIDs = Set(fetchedBeforeFirstUpload.compactMap(UUID.init(uuidString:)))
        if store.content.hasExamples, !fetchedIDs.isEmpty {
            store.keepOnly(fetchedIDs)
        }
        engine.state.add(pendingRecordZoneChanges: Self.firstUpload(of: store.content, except: fetchedBeforeFirstUpload))
        saved.didFirstUpload = true
        fetchedBeforeFirstUpload = []
        persist()
    }

    /// What this device sends when it first meets iCloud: every project and task and the state
    /// record, but not the records iCloud has just brought (`fetched`, by record name).
    static func firstUpload(of content: DayStore.Content, except fetched: Set<String>) -> [CKSyncEngine.PendingRecordZoneChange] {
        var names = (content.projects.map(\.id) + content.tasks.map(\.id)).map(\.uuidString)
        names.append(Self.stateID.recordName)
        return names
            .filter { !fetched.contains($0) }
            .map { .saveRecord(CKRecord.ID(recordName: $0, zoneID: Self.zoneID)) }
    }

    // MARK: Records

    static func recordID(_ id: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: id.uuidString, zoneID: zoneID)
    }

    /// The record as it should be saved now, or `nil` when the item is gone.
    private func record(for recordID: CKRecord.ID) -> CKRecord? {
        let name = recordID.recordName
        if recordID == Self.stateID {
            let record = base(RecordType.state, recordID)
            Self.write(focusStart: store.focusStart, othersPlace: store.othersPlace, to: record)
            return record
        }
        guard let id = UUID(uuidString: name) else { return nil }
        let content = store.content
        if let index = content.tasks.firstIndex(where: { $0.id == id }) {
            let record = base(RecordType.task, recordID)
            Self.write(content.tasks[index], order: index, to: record)
            return record
        }
        if let index = content.projects.firstIndex(where: { $0.id == id }) {
            let record = base(RecordType.project, recordID)
            Self.write(content.projects[index], order: index, to: record)
            return record
        }
        return nil
    }

    /// The fields of the state record.
    static func write(focusStart: Date?, othersPlace: Int, to record: CKRecord) {
        record["focusStart"] = focusStart
        record["othersPlace"] = othersPlace
    }

    /// The fields of a task's record; `order` is its place in the list.
    static func write(_ task: PlanTask, order: Int, to record: CKRecord) {
        record["title"] = task.title
        record["isDone"] = task.isDone
        record["day"] = task.day
        record["start"] = task.start
        record["duration"] = task.duration
        record["projectID"] = task.projectID?.uuidString
        record["order"] = Double(order)
    }

    /// The fields of a project's record; `order` is its place in the list.
    static func write(_ project: Project, order: Int, to record: CKRecord) {
        record["name"] = project.name
        record["order"] = Double(order)
    }

    /// The record CloudKit already knows, to change it; a new one otherwise.
    private func base(_ type: String, _ recordID: CKRecord.ID) -> CKRecord {
        if let data = saved.systemFields[recordID.recordName],
           let coder = try? NSKeyedUnarchiver(forReadingFrom: data) {
            coder.requiresSecureCoding = true
            if let record = CKRecord(coder: coder) { return record }
        }
        return CKRecord(recordType: type, recordID: recordID)
    }

    private func remember(_ record: CKRecord) {
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: coder)
        saved.systemFields[record.recordID.recordName] = coder.encodedData
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: What iCloud says

    private func fetched(_ event: CKSyncEngine.Event.FetchedRecordZoneChanges) {
        var remote = DayStore.Remote()
        for modification in event.modifications {
            let record = modification.record
            let name = record.recordID.recordName
            remember(record)
            if !saved.didFirstUpload { fetchedBeforeFirstUpload.insert(name) }
            Self.read(
                record, into: &remote,
                stateIsPending: engine.state.pendingRecordZoneChanges.contains(.saveRecord(Self.stateID))
            )
        }
        for deletion in event.deletions {
            let name = deletion.recordID.recordName
            saved.systemFields[name] = nil
            if let id = UUID(uuidString: name) { remote.deleted.insert(id) }
        }
        store.apply(remote)
        persist()
    }

    /// Takes one record iCloud brought into `remote`; a record that cannot be read is left out.
    /// `stateIsPending`: this device has a change of focus or of the place of "Others" not sent yet.
    static func read(_ record: CKRecord, into remote: inout DayStore.Remote, stateIsPending: @autoclosure () -> Bool) {
        let name = record.recordID.recordName
        switch record.recordType {
        case RecordType.state:
            // A focus change of this device not sent yet is newer than what iCloud holds
            // (which can be this device's own earlier change): it wins.
            guard !stateIsPending() else { return }
            remote.focusStart = .some(record["focusStart"] as? Date)
            remote.othersPlace = record["othersPlace"] as? Int
        case RecordType.task:
            guard let id = UUID(uuidString: name), let day = record["day"] as? Date else { return }
            let task = PlanTask(
                id: id,
                projectID: (record["projectID"] as? String).flatMap(UUID.init(uuidString:)),
                title: record["title"] as? String ?? "",
                isDone: record["isDone"] as? Bool ?? false,
                day: day,
                start: record["start"] as? Double,
                duration: record["duration"] as? Double ?? 1
            )
            remote.tasks.append((task, record["order"] as? Double ?? 0))
        case RecordType.project:
            guard let id = UUID(uuidString: name) else { return }
            let project = Project(id: id, name: record["name"] as? String ?? "")
            remote.projects.append((project, record["order"] as? Double ?? 0))
        default:
            break
        }
    }

    private func sent(_ event: CKSyncEngine.Event.SentRecordZoneChanges) {
        event.savedRecords.forEach(remember)
        for recordID in event.deletedRecordIDs {
            saved.systemFields[recordID.recordName] = nil
        }
        var again: [CKSyncEngine.PendingRecordZoneChange] = []
        for failure in event.failedRecordSaves {
            let recordID = failure.record.recordID
            switch failure.error.code {
            case .serverRecordChanged:
                // The other device changed it meanwhile: save ours on top of that version.
                if let server = failure.error.serverRecord { remember(server) }
                again.append(.saveRecord(recordID))
            case .zoneNotFound, .userDeletedZone:
                engine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: Self.zoneID))])
                again.append(.saveRecord(recordID))
            case .unknownItem:
                // CloudKit no longer has it: save it as new.
                saved.systemFields[recordID.recordName] = nil
                again.append(.saveRecord(recordID))
            default:
                // The engine retries what is temporary by itself.
                Self.log.error("Save failed: \(failure.error)")
            }
        }
        engine.state.add(pendingRecordZoneChanges: again)
        persist()
    }

    /// Another iCloud account, or none: forget the bookkeeping, keep the plan on this device.
    private func accountChanged(_ event: CKSyncEngine.Event.AccountChange) {
        switch event.changeType {
        case .signIn:
            firstUploadIfNeeded()
        case .signOut, .switchAccounts:
            saved = Saved()
            persist()
        @unknown default:
            break
        }
    }
}

extension CloudSync: CKSyncEngineDelegate {
    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        switch event {
        case .stateUpdate(let update):
            saved.engine = update.stateSerialization
            persist()
        case .accountChange(let change):
            accountChanged(change)
        case .fetchedRecordZoneChanges(let changes):
            fetched(changes)
        case .sentRecordZoneChanges(let changes):
            sent(changes)
        default:
            break
        }
    }

    func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let scope = context.options.scope
        let pending = syncEngine.state.pendingRecordZoneChanges.filter { scope.contains($0) }
        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pending) { recordID in
            if let record = await self.record(for: recordID) { return record }
            syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
            return nil
        }
    }
}
