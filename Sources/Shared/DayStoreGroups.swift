import Foundation

/// Which groups of tasks the list shows, and in what order.
extension DayStore {
    /// The groups of the list in order: the projects, with "Others" (`nil`) before the project at
    /// `othersPlace`.
    var groupOrder: [Project.ID?] {
        var order: [Project.ID?] = projects.map(\.id)
        order.insert(nil, at: min(othersPlace, projects.count))
        return order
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

    /// The groups the list shows now, top to bottom (`groupOrder`, `showsGroup`). The group of
    /// the `active` task goes first; the others keep their order (Nace, 2026-12-22).
    func shownGroups(
        staying: Set<PlanTask.ID> = [], addingToOthers: Bool, active: PlanTask? = nil
    ) -> [Project.ID?] {
        var groups = groupOrder.filter {
            showsGroup($0, inFocus: isFocusing, staying: staying, addingToOthers: addingToOthers)
        }
        if let active, let index = groups.firstIndex(of: active.projectID) {
            groups.insert(groups.remove(at: index), at: 0)
        }
        return groups
    }

    /// In focus today, the task on the schedule at `hour`: the active task, highlighted in its
    /// row, its project first in the list. The earliest when several overlap; one just ticked
    /// (`staying`) stays active until it leaves the list.
    func activeTask(at hour: Double, staying: Set<PlanTask.ID> = []) -> PlanTask? {
        guard isFocusing, isToday else { return nil }
        return scheduled.first { task in
            guard let start = task.start, start <= hour, hour < start + task.duration else { return false }
            return !task.isDone || staying.contains(task.id)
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
}
