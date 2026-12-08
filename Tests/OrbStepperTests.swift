import Testing
@testable import Worktide

struct OrbStepperTests {
    /// Runs the stepper until it rests, and returns every phase it arrived in on the way.
    private func run(_ stepper: inout OrbStepper) -> [Int] {
        var visited: [Int] = []
        var last = stepper.from
        for _ in 0 ..< 2000 {
            stepper.advance(by: 0.05)
            if stepper.from != last {
                last = stepper.from
                visited.append(last)
            }
        }
        #expect(stepper.from == stepper.to)
        return visited
    }

    @Test func oneTickIsOneStep() {
        var stepper = OrbStepper(stage: 1)
        stepper.setStage(2, direction: 1)
        #expect(stepper.to == 1)
        stepper.advance(by: 1.25)
        #expect(stepper.x == 0.5)
        #expect(run(&stepper) == [1])
    }

    @Test func stageFiveReachesTheSunThroughThePassage() {
        var stepper = OrbStepper(stage: 5)
        stepper.setStage(6, direction: 1)
        #expect(run(&stepper) == [OrbStageTimeline.passage, OrbStageTimeline.sun])
    }

    @Test func theSunStepsOnIntoStageOne() {
        var stepper = OrbStepper(stage: 6)
        stepper.setStage(1, direction: 1)
        #expect(stepper.to == 0)
        #expect(run(&stepper) == [0])
    }

    @Test func untickingStepsBack() {
        var stepper = OrbStepper(stage: 3)
        stepper.setStage(2, direction: -1)
        #expect(stepper.from == 1 && stepper.to == 2 && stepper.x == 1)
        _ = run(&stepper)
        #expect(stepper.from == 1)

        var fromSun = OrbStepper(stage: 6)
        fromSun.setStage(5, direction: -1)
        #expect(fromSun.from == 4 && fromSun.to == OrbStageTimeline.sun)
        _ = run(&fromSun)
        #expect(fromSun.from == 4)

        var acrossTheCycle = OrbStepper(stage: 1)
        acrossTheCycle.setStage(6, direction: -1)
        #expect(acrossTheCycle.from == OrbStageTimeline.sun && acrossTheCycle.to == 0)
        _ = run(&acrossTheCycle)
        #expect(acrossTheCycle.from == OrbStageTimeline.sun)
    }

    @Test func quickTicksQueueUp() {
        var stepper = OrbStepper(stage: 1)
        stepper.setStage(2, direction: 1)
        stepper.setStage(3, direction: 1)
        #expect(stepper.destination == 2)
        #expect(run(&stepper) == [1, 2])
    }
}
