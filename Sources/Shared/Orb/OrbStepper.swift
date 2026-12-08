import Foundation

/// The orb's clock in Worktide: it holds a phase, or steps from one phase to a neighbour, one step
/// at a time, as tasks are ticked and unticked. Ported from the design canvas's `orb.js`.
struct OrbStepper {
    /// The phase held, or the lower end of a running step.
    private(set) var from: Int
    /// Equal to `from` while holding; otherwise the phase a forward step ends in (a backward step
    /// runs the same pair with `x` going 1 → 0).
    private(set) var to: Int
    /// Linear progress of the running step, 0…1.
    private(set) var x: Double = 0
    /// Seconds since `from` was entered.
    private(set) var local: Double = 0

    private var direction = 1
    private var queue: [(phase: Int, direction: Int)] = []

    init(stage: Int) {
        from = OrbStageTimeline.phase(ofStage: stage)
        to = from
    }

    /// The phase the orb will rest in once every queued step has run.
    var destination: Int {
        queue.last?.phase ?? (direction > 0 ? to : from)
    }

    /// Go to stage 1…6, stepping through every stage on the way.
    /// `direction`: +1 a task was ticked, −1 unticked (decides which way round stage 6 ↔ 1 goes).
    mutating func setStage(_ stage: Int, direction: Int) {
        typealias T = OrbStageTimeline
        let target = T.phase(ofStage: stage)
        let end = destination
        guard target != end else { return }
        if end == T.sun, target == 0, direction > 0 {
            queue.append((0, 1))            // the cycle: sun → stage 1
        } else if end == 0, target == T.sun, direction < 0 {
            queue.append((T.sun, -1))       // and back across it
        } else if target > end {
            for k in (end + 1) ... target where k != T.passage || target == T.sun {
                queue.append((k, 1))        // stage 5 reaches the sun through the passage
            }
        } else {
            for k in (target ..< end).reversed() where k != T.passage {
                queue.append((k, -1))
            }
        }
        startNext()
    }

    /// Rest in `stage` at once, with no steps (Reduce Motion, or a different day's tasks).
    mutating func jump(toStage stage: Int) {
        from = OrbStageTimeline.phase(ofStage: stage)
        to = from
        x = 0
        local = 0
        direction = 1
        queue = []
    }

    mutating func advance(by dt: Double) {
        local += dt
        if from != to {
            x += Double(direction) * dt / OrbStageTimeline.steps[from]
            if direction > 0, x >= 1 {
                from = to
                x = 0
                local = 0
            } else if direction < 0, x <= 0 {
                to = from
                x = 0
                direction = 1
            }
        }
        startNext()
    }

    private mutating func startNext() {
        guard from == to, !queue.isEmpty else { return }
        let next = queue.removeFirst()
        direction = next.direction
        if next.direction > 0 {
            to = next.phase
            x = 0
        } else {
            to = from
            from = next.phase
            x = 1
            local = 0
        }
    }
}
