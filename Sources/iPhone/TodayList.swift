import BernaDesignSystem
import SwiftUI

/// The tasks outside any project (`nil`), or one project's tasks.
struct TaskGroup: Hashable {
    var projectID: Project.ID?
}

/// A place in the list that has a frame: a dragged task lands by these.
enum Slot: Hashable {
    case task(PlanTask.ID)
    case header(TaskGroup)
    case end(TaskGroup)
}

/// Where a dragged task goes when dropped.
enum DropTarget: Equatable {
    case before(PlanTask.ID)
    case end(TaskGroup)
}

/// What the rows of the list share: which one is being edited, added to, swiped or dragged.
@MainActor
final class TodayList: ObservableObject {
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

    /// Ticks the task or takes its tick back.
    func toggle(_ task: PlanTask, in store: DayStore) {
        let wasDone = task.isDone, id = task.id
        withAnimation(phoneMotion(BernaMotion.standard)) { store.toggleDone(id) }
        // A tick stays a moment, struck through, and can be undone; a tick taken back in that
        // moment keeps the task in the list, and its "Undo" goes.
        if wasDone {
            leaving.remove(id)
            if undo?.taskID == id { undo = nil }
        } else {
            ticked(id) { [store] in
                if store.task(id)?.isDone == true { store.toggleDone(id) }
            }
        }
    }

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

/// What the "Undo" at the bottom of the screen undoes.
struct UndoOffer: Equatable {
    let id = UUID()
    let message: String
    /// The task it is about.
    let taskID: PlanTask.ID
    /// Takes back exactly this change, not whatever came last (QA 2026-12-08).
    let revert: () -> Void

    static func == (a: UndoOffer, b: UndoOffer) -> Bool { a.id == b.id }
}
