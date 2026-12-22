import Foundation

/// A project is a group of tasks. Projects are optional: a task can also stand on its own.
struct Project: Identifiable, Equatable, Codable {
    let id: UUID
    var name: String

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}

/// The smallest unit: it has its own "done" tick and, once scheduled, its own box in the schedule.
struct PlanTask: Identifiable, Equatable, Codable {
    let id: UUID
    /// `nil` for a task that stands on its own, outside any project.
    var projectID: UUID?
    var title: String
    var isDone = false
    /// Start of the day the task belongs to.
    var day: Date
    /// Start time in hours since midnight (9.5 = 09:30); `nil` while not scheduled.
    var start: Double?
    /// Length in hours.
    var duration: Double = 1

    init(
        id: UUID = UUID(), projectID: UUID?, title: String, isDone: Bool = false,
        day: Date, start: Double? = nil, duration: Double = 1
    ) {
        self.id = id
        self.projectID = projectID
        self.title = title
        self.isDone = isDone
        self.day = day
        self.start = start
        self.duration = duration
    }

    var end: Double? { start.map { $0 + duration } }
}

/// The part of the day the schedule shows, in hours since midnight.
struct DayHours: Equatable {
    var first: Double = 8
    var last: Double = 18
}

/// The rules of a day, as pure functions.
enum DayPlan {
    /// Tasks start and end on the half hour.
    static let slot: Double = 0.5

    /// Order of a project's list: the user's own order, with ticked tasks at the bottom.
    static func listOrder(_ tasks: [PlanTask]) -> [PlanTask] {
        tasks.filter { !$0.isDone } + tasks.filter(\.isDone)
    }

    /// The first free start for a task of `duration` hours, at or after `earliest`, that does not
    /// overlap a scheduled task and ends within the day. `nil` when the day is full.
    static func freeSlot(duration: Double, among tasks: [PlanTask], earliest: Double, in hours: DayHours) -> Double? {
        var start = max(hours.first, (earliest / slot).rounded(.up) * slot)
        while start + duration <= hours.last {
            let overlaps = tasks.contains { task in
                guard let s = task.start, let e = task.end else { return false }
                return start < e && s < start + duration
            }
            if !overlaps { return start }
            start += slot
        }
        return nil
    }

    /// A dropped task starts on the nearest half hour and stays inside the day.
    static func snappedStart(_ hour: Double, duration: Double, in hours: DayHours) -> Double {
        let snapped = (hour / slot).rounded() * slot
        return max(hours.first, min(snapped, hours.last - duration))
    }

    /// Dragging a box's top edge by `delta` hours: the start moves on the half hour, the end stays.
    /// The task keeps at least one slot and stays inside the day.
    static func movingStart(
        of start: Double, duration: Double, by delta: Double, in hours: DayHours
    ) -> (start: Double, duration: Double) {
        let end = start + duration
        let snapped = ((start + delta) / slot).rounded() * slot
        let newStart = min(max(snapped, hours.first), end - slot)
        return (newStart, end - newStart)
    }

    /// Dragging a box's bottom edge by `delta` hours: the end moves on the half hour, the start stays.
    static func movingEnd(of start: Double, duration: Double, by delta: Double, in hours: DayHours) -> Double {
        let snapped = ((start + duration + delta) / slot).rounded() * slot
        return min(max(snapped, start + slot), hours.last) - start
    }

    /// The hours to draw: the chosen day, widened to whole hours so no scheduled task falls outside.
    static func visibleHours(_ hours: DayHours, tasks: [PlanTask]) -> DayHours {
        var visible = hours
        for task in tasks {
            guard let start = task.start, let end = task.end else { continue }
            visible.first = min(visible.first, start.rounded(.down))
            visible.last = max(visible.last, end.rounded(.up))
        }
        return visible
    }

    /// Where a box sits when tasks overlap: tasks that share time stand side by side, each in a
    /// `column` out of `count` equal columns.
    struct Column: Equatable {
        var column: Int
        var count: Int
    }

    static func columns(for tasks: [PlanTask]) -> [PlanTask.ID: Column] {
        let scheduled = tasks
            .compactMap { task in task.start.map { (task: task, start: $0, end: $0 + task.duration) } }
            .sorted { ($0.start, -$0.end) < ($1.start, -$1.end) }
        var result: [PlanTask.ID: Column] = [:]
        var group: [PlanTask.ID] = []      // tasks that overlap, directly or through one another
        var columnEnds: [Double] = []      // when each column of the group is free again

        func closeGroup() {
            for id in group { result[id]?.count = columnEnds.count }
            group = []
            columnEnds = []
        }

        for item in scheduled {
            if let latest = columnEnds.max(), item.start >= latest { closeGroup() }
            let column = columnEnds.firstIndex { $0 <= item.start } ?? columnEnds.count
            if column == columnEnds.count { columnEnds.append(item.end) } else { columnEnds[column] = item.end }
            result[item.task.id] = Column(column: column, count: 1)
            group.append(item.task.id)
        }
        closeGroup()
        return result
    }

    /// Stage 1…6 of the orb: each finished task moves it one stage, then round again.
    static func orbStage(doneCount: Int) -> Int {
        doneCount % 6 + 1
    }

    /// "09:30"
    static func timeLabel(_ hour: Double) -> String {
        let minutes = Int((hour * 60).rounded())
        return String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    /// "10:00–10:45": a scheduled task's start and end, on the phone and the Mac.
    static func timeRange(_ start: Double, _ end: Double) -> String {
        "\(timeLabel(start))–\(timeLabel(end))"
    }
}
