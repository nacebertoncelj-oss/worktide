import Foundation

/// One request from Claude. The MCP server in `mcp/` writes it as a file; `ClaudeInbox` reads it.
struct ClaudeRequest: Codable {
    /// `plan`, `add_task`, `update_task`, `delete_task`, `add_project`, `rename_project`,
    /// `delete_project` or `start_focus`.
    var action: String
    /// "2026-12-14"; today when missing.
    var day: String?
    var task: UUID?
    /// A project's id or name; "" is no project ("Others").
    var project: String?
    var title: String?
    var name: String?
    var done: Bool?
    /// "09:30"; "" takes the task off the schedule.
    var start: String?
    /// Length in minutes.
    var minutes: Int?
}

/// The answer: what went wrong, or the day's plan after the request.
struct ClaudeReply: Codable, Equatable {
    struct Project: Codable, Equatable {
        var id: UUID
        var name: String
    }

    struct Task: Codable, Equatable {
        var id: UUID
        var title: String
        var project: String?
        var done: Bool
        var start: String?
        var minutes: Int
    }

    var error: String?
    var day: String?
    var focusing: Bool?
    var projects: [Project]?
    var tasks: [Task]?
}

private struct ClaudeError: Error {
    var message: String
    init(_ message: String) { self.message = message }
}

extension DayStore {
    /// Does what Claude asked through the same actions the window uses, so every change is
    /// saved, synced and a step to undo.
    func answer(_ request: ClaudeRequest, now: Date = .now) -> ClaudeReply {
        do {
            return try run(request, now: now)
        } catch {
            return ClaudeReply(error: (error as? ClaudeError)?.message ?? "\(error)")
        }
    }

    private func run(_ request: ClaudeRequest, now: Date) throws -> ClaudeReply {
        guard !isLoading else { throw ClaudeError("Worktide is still loading the plan from iCloud. Try again in a moment.") }
        let calendar = Calendar.current
        var day = try request.day.map(Self.day) ?? calendar.startOfDay(for: now)

        // In focus the list is only ticked (Nace, 2026-12-07); Claude may also add a task
        // (Nace, 2026-12-14).
        let onlyTicks = request.action == "update_task" && request.title == nil && request.project == nil
            && request.day == nil && request.start == nil && request.minutes == nil
        if isFocusing, !["plan", "add_task"].contains(request.action), !onlyTicks {
            throw ClaudeError("Worktide is in focus: tasks can only be added or marked done until focus ends.")
        }

        switch request.action {
        case "plan":
            break

        case "add_task":
            let title = try Self.text(request.title, "title")
            let projectID = try request.project.flatMap(project)
            let duration = request.minutes.map(Self.hours) ?? settings.defaultTaskLength
            addTask(title, to: projectID, start: try request.start.flatMap(Self.start), duration: duration, day: day)

        case "update_task":
            guard let id = request.task, var task = task(id) else { throw ClaudeError("There is no task with that id.") }
            if let title = request.title { rename(id, to: try Self.text(title, "title")) }
            if let reference = request.project {
                let projectID = try project(reference)
                if projectID != task.projectID { moveTask(id, toEndOf: projectID) }
            }
            if request.day != nil, day != task.day {
                moveTask(id, toDay: day, name: "Move to Another Day")
                task.start = nil
            }
            if request.start != nil || request.minutes != nil {
                let start = try request.start.map(Self.start) ?? task.start
                setTime(id, start: start, duration: request.minutes.map(Self.hours) ?? task.duration)
            }
            if let done = request.done, done != task.isDone { toggleDone(id) }
            day = self.task(id)?.day ?? day

        case "delete_task":
            guard let id = request.task, let task = task(id) else { throw ClaudeError("There is no task with that id.") }
            day = task.day
            deleteTask(id)

        case "add_project":
            addProject(try Self.text(request.name, "name"))

        case "rename_project":
            guard let id = try request.project.flatMap(project) else { throw ClaudeError("Say which project.") }
            renameProject(id, to: try Self.text(request.name, "name"))

        case "delete_project":
            guard let id = try request.project.flatMap(project) else { throw ClaudeError("Say which project.") }
            deleteProject(id)

        case "start_focus":
            startFocus(now: now)

        default:
            throw ClaudeError("Worktide does not know the action “\(request.action)”.")
        }
        return plan(of: day)
    }

    private func plan(of day: Date) -> ClaudeReply {
        ClaudeReply(
            day: Self.dayFormat.string(from: day),
            focusing: isFocusing,
            projects: projects.map { .init(id: $0.id, name: $0.name) },
            tasks: tasks.filter { $0.day == day }.map { task in
                .init(
                    id: task.id, title: task.title, project: projectName(of: task), done: task.isDone,
                    start: task.start.map { String(format: "%02d:%02d", Int($0), Int(($0 * 60).rounded()) % 60) },
                    minutes: Int((task.duration * 60).rounded())
                )
            }
        )
    }

    /// The project with this id or name; `nil` for "" (no project).
    private func project(_ reference: String) throws -> Project.ID? {
        if reference.isEmpty { return nil }
        let found = projects.first { $0.id.uuidString == reference.uppercased() }
            ?? projects.first { $0.name.compare(reference, options: .caseInsensitive) == .orderedSame }
        guard let found else { throw ClaudeError("There is no project “\(reference)”.") }
        return found.id
    }

    private static let dayFormat: DateFormatter = {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd"
        return format
    }()

    private static func day(_ text: String) throws -> Date {
        guard let date = dayFormat.date(from: text) else { throw ClaudeError("“\(text)” is not a day like 2026-12-14.") }
        return Calendar.current.startOfDay(for: date)
    }

    /// "09:30" as hours since midnight, on the half hour; `nil` for "" (not scheduled).
    private static func start(_ text: String) throws -> Double? {
        if text.isEmpty { return nil }
        let parts = text.split(separator: ":").map { Int($0) }
        guard parts.count == 2, let hour = parts[0], let minute = parts[1], (0..<24).contains(hour), (0..<60).contains(minute)
        else { throw ClaudeError("“\(text)” is not a time like 09:30.") }
        return ((Double(hour) + Double(minute) / 60) / DayPlan.slot).rounded() * DayPlan.slot
    }

    /// Minutes as hours, in whole half hours and at least one.
    private static func hours(_ minutes: Int) -> Double {
        max(DayPlan.slot, (Double(minutes) / 60 / DayPlan.slot).rounded() * DayPlan.slot)
    }

    private static func text(_ text: String?, _ field: String) throws -> String {
        let trimmed = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ClaudeError("The \(field) is missing.") }
        return trimmed
    }
}
