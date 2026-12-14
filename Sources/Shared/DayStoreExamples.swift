import Foundation

/// The example data of a first launch.
extension DayStore {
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
