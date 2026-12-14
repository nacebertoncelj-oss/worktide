import Foundation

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
