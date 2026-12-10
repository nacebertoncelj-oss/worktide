import CoreGraphics

/// Six numbered circles placed at random, without overlap, inside the board.
struct ChallengeBoard: Equatable {
    static let circleCount = 6

    /// Circle centres; index 0 is circle "1".
    let centers: [CGPoint]
    let radius: CGFloat

    /// Places the circles with rejection sampling. Centres stay at least `radius` from every edge
    /// and `minimumGap` apart edge to edge, so each one is a clear finger target. No circle lies
    /// in the way of a straight stroke from one number to the next (Nace, 2026-12-10): each stays
    /// `radius + minimumGap` from the line between every next pair.
    static func random(
        in size: CGSize,
        radius: CGFloat,
        minimumGap: CGFloat,
        using generator: inout some RandomNumberGenerator
    ) -> ChallengeBoard {
        let xRange = radius...max(radius, size.width - radius)
        let yRange = radius...max(radius, size.height - radius)
        let minimumDistance = 2 * radius + minimumGap
        let clearance = radius + minimumGap

        var centers: [CGPoint] = []
        var attempts = 0
        while centers.count < circleCount {
            attempts += 1
            if attempts > 2_000 {
                // Board too crowded for this layout: start the placement over.
                centers.removeAll()
                attempts = 0
            }
            let candidate = CGPoint(
                x: CGFloat.random(in: xRange, using: &generator),
                y: CGFloat.random(in: yRange, using: &generator)
            )
            guard centers.allSatisfy({ $0.distance(to: candidate) >= minimumDistance }) else { continue }
            // The new stroke, from the last circle to this one, passes no earlier circle…
            if let last = centers.last,
               centers.dropLast().contains(where: { $0.distance(toSegment: last, candidate) < clearance }) {
                continue
            }
            // …and this circle sits on none of the earlier strokes.
            if zip(centers, centers.dropFirst()).contains(where: { candidate.distance(toSegment: $0, $1) < clearance }) {
                continue
            }
            centers.append(candidate)
        }
        return ChallengeBoard(centers: centers, radius: radius)
    }

    /// The circle under `point`, if any.
    func circle(at point: CGPoint) -> Int? {
        centers.firstIndex { $0.distance(to: point) <= radius }
    }
}

/// Progress through one stroke: circles must be touched 1, 2, 3 … in order.
struct ChallengeStroke: Equatable {
    enum Outcome: Equatable {
        /// Nothing changed: the finger is on a circle already connected.
        case unchanged
        case advanced
        case completed
        /// Touched a circle out of order. The stroke starts over.
        case mistake
    }

    private(set) var connected = 0

    var isComplete: Bool { connected == ChallengeBoard.circleCount }

    mutating func touch(_ index: Int) -> Outcome {
        guard !isComplete else { return .unchanged }
        if index == connected {
            connected += 1
            return isComplete ? .completed : .advanced
        }
        if index < connected { return .unchanged }
        connected = 0
        return .mistake
    }

    mutating func reset() {
        connected = 0
    }
}

extension CGPoint {
    func distance(to other: CGPoint) -> CGFloat {
        hypot(x - other.x, y - other.y)
    }

    /// The shortest distance to the line segment from `a` to `b`.
    func distance(toSegment a: CGPoint, _ b: CGPoint) -> CGFloat {
        let dx = b.x - a.x, dy = b.y - a.y
        let lengthSquared = dx * dx + dy * dy
        guard lengthSquared > 0 else { return distance(to: a) }
        let t = max(0, min(1, ((x - a.x) * dx + (y - a.y) * dy) / lengthSquared))
        return distance(to: CGPoint(x: a.x + t * dx, y: a.y + t * dy))
    }
}
