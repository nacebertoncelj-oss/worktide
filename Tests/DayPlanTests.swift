import Foundation
import Testing
@testable import Worktide

struct DayPlanTests {
    private let day = Date(timeIntervalSince1970: 0)
    private let project = UUID()
    private let hours = DayHours(first: 8, last: 18)

    private func task(_ title: String, done: Bool = false, start: Double? = nil, duration: Double = 1) -> PlanTask {
        PlanTask(projectID: project, title: title, isDone: done, day: day, start: start, duration: duration)
    }

    @Test func listKeepsTheUsersOrderWithTickedTasksAtTheBottom() {
        let tasks = [
            task("done first", done: true, start: 8),
            task("no time"),
            task("late", start: 14),
            task("early", start: 9),
            task("done last", done: true),
        ]
        #expect(DayPlan.listOrder(tasks).map(\.title) == ["no time", "late", "early", "done first", "done last"])
    }

    @Test func freeSlotSkipsBusyTimeAndStartsOnTheHalfHour() {
        let busy = [task("a", start: 10, duration: 1), task("b", start: 11.5, duration: 1)]
        #expect(DayPlan.freeSlot(duration: 1, among: busy, earliest: 10.2, in: hours) == 12.5)
        #expect(DayPlan.freeSlot(duration: 0.5, among: busy, earliest: 10.2, in: hours) == 11)
        #expect(DayPlan.freeSlot(duration: 1, among: [], earliest: 6, in: hours) == 8)
    }

    @Test func freeSlotIsNilWhenTheDayIsFull() {
        let busy = [task("all day", start: 8, duration: 10)]
        #expect(DayPlan.freeSlot(duration: 0.5, among: busy, earliest: 8, in: hours) == nil)
        #expect(DayPlan.freeSlot(duration: 1, among: [], earliest: 17.5, in: hours) == nil)
    }

    @Test func droppedTaskSnapsToTheHalfHourInsideTheDay() {
        #expect(DayPlan.snappedStart(9.3, duration: 1, in: hours) == 9.5)
        #expect(DayPlan.snappedStart(7, duration: 1, in: hours) == 8)
        #expect(DayPlan.snappedStart(17.9, duration: 1.5, in: hours) == 16.5)
    }

    @Test func draggingTheTopEdgeMovesTheStartAndKeepsTheEnd() {
        #expect(DayPlan.movingStart(of: 10, duration: 1, by: -0.6, in: hours) == (9.5, 1.5))
        #expect(DayPlan.movingStart(of: 10, duration: 1, by: 2, in: hours) == (10.5, 0.5))
        #expect(DayPlan.movingStart(of: 9, duration: 1, by: -5, in: hours) == (8, 2))
    }

    @Test func draggingTheBottomEdgeMovesTheEndAndKeepsTheStart() {
        #expect(DayPlan.movingEnd(of: 10, duration: 1, by: 0.4, in: hours) == 1.5)
        #expect(DayPlan.movingEnd(of: 10, duration: 1, by: -3, in: hours) == 0.5)
        #expect(DayPlan.movingEnd(of: 17, duration: 0.5, by: 4, in: hours) == 1)
    }

    @Test func visibleHoursWidenToFitEveryTask() {
        let tasks = [task("early", start: 6.5, duration: 1), task("late", start: 18, duration: 1.5), task("no time")]
        #expect(DayPlan.visibleHours(hours, tasks: tasks) == DayHours(first: 6, last: 20))
        #expect(DayPlan.visibleHours(hours, tasks: []) == hours)
    }

    @Test func overlappingTasksStandSideBySide() {
        let a = task("a", start: 9, duration: 2)
        let b = task("b", start: 10, duration: 1)
        let c = task("c", start: 10.5, duration: 1)   // overlaps a and b
        let d = task("d", start: 11, duration: 1)     // overlaps c only; reuses the first free column
        let alone = task("alone", start: 14, duration: 1)
        let columns = DayPlan.columns(for: [a, b, c, d, alone, task("no time")])

        #expect(columns[a.id] == .init(column: 0, count: 3))
        #expect(columns[b.id] == .init(column: 1, count: 3))
        #expect(columns[c.id] == .init(column: 2, count: 3))
        #expect(columns[d.id] == .init(column: 0, count: 3))
        #expect(columns[alone.id] == .init(column: 0, count: 1))
        #expect(columns.count == 5)
    }

    @Test func tasksThatOnlyTouchDoNotOverlap() {
        let a = task("a", start: 9, duration: 1)
        let b = task("b", start: 10, duration: 1)
        let columns = DayPlan.columns(for: [a, b])
        #expect(columns[a.id] == .init(column: 0, count: 1))
        #expect(columns[b.id] == .init(column: 0, count: 1))
    }

    @Test func orbStageFollowsFinishedTasksAndCycles() {
        #expect((0 ... 7).map(DayPlan.orbStage) == [1, 2, 3, 4, 5, 6, 1, 2])
    }

    @Test func timeLabel() {
        #expect(DayPlan.timeLabel(8) == "08:00")
        #expect(DayPlan.timeLabel(13.5) == "13:30")
    }

    @Test func timeRange() {
        #expect(DayPlan.timeRange(10, 10.75) == "10:00–10:45")
    }
}
