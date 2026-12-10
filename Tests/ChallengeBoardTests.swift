import CoreGraphics
import Testing
@testable import Worktide

/// Deterministic generator so failures can be reproduced.
private struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

struct ChallengeBoardTests {
    @Test(arguments: 0..<200)
    func circlesFitAndNeverOverlap(seed: Int) {
        var generator = SplitMix64(state: UInt64(seed))
        let size = CGSize(width: 330, height: 480)
        let board = ChallengeBoard.random(in: size, radius: 28, minimumGap: 16, using: &generator)

        #expect(board.centers.count == ChallengeBoard.circleCount)
        for (i, a) in board.centers.enumerated() {
            #expect(a.x >= 28 && a.x <= size.width - 28)
            #expect(a.y >= 28 && a.y <= size.height - 28)
            for b in board.centers[(i + 1)...] {
                #expect(a.distance(to: b) >= 2 * 28 + 16)
            }
        }
    }

    /// The Mac's square board (popup width less its padding) with 44 pt circles.
    @Test(arguments: 0..<200)
    func circlesFitOnTheMacBoard(seed: Int) {
        var generator = SplitMix64(state: UInt64(seed))
        let side: CGFloat = 304
        let board = ChallengeBoard.random(in: CGSize(width: side, height: side), radius: 22, minimumGap: 16, using: &generator)

        #expect(board.centers.count == ChallengeBoard.circleCount)
        for (i, a) in board.centers.enumerated() {
            #expect(a.x >= 22 && a.x <= side - 22 && a.y >= 22 && a.y <= side - 22)
            for b in board.centers[(i + 1)...] {
                #expect(a.distance(to: b) >= 2 * 22 + 16)
            }
        }
    }

    /// A straight stroke from each number to the next passes no other circle, on the phone's
    /// and the Mac's boards.
    @Test(arguments: 0..<200)
    func noCircleLiesBetweenNextNumbers(seed: Int) {
        for (size, radius) in [(CGSize(width: 330, height: 480), CGFloat(28)), (CGSize(width: 304, height: 304), CGFloat(22))] {
            var generator = SplitMix64(state: UInt64(seed))
            let board = ChallengeBoard.random(in: size, radius: radius, minimumGap: 16, using: &generator)
            for i in 0 ..< ChallengeBoard.circleCount - 1 {
                let a = board.centers[i], b = board.centers[i + 1]
                for (k, other) in board.centers.enumerated() where k != i && k != i + 1 {
                    #expect(other.distance(toSegment: a, b) >= radius + 16, "Circle \(k + 1) lies between \(i + 1) and \(i + 2)")
                }
            }
        }
    }

    @Test func segmentDistance() {
        let a = CGPoint(x: 0, y: 0), b = CGPoint(x: 10, y: 0)
        #expect(CGPoint(x: 5, y: 3).distance(toSegment: a, b) == 3)
        #expect(CGPoint(x: -4, y: 3).distance(toSegment: a, b) == 5)
        #expect(CGPoint(x: 14, y: 3).distance(toSegment: a, b) == 5)
    }

    @Test func hitTestFindsCircleUnderFinger() {
        let board = ChallengeBoard(centers: [CGPoint(x: 50, y: 50), CGPoint(x: 200, y: 200)], radius: 28)
        #expect(board.circle(at: CGPoint(x: 60, y: 45)) == 0)
        #expect(board.circle(at: CGPoint(x: 120, y: 120)) == nil)
    }
}

struct ChallengeStrokeTests {
    @Test func inOrderCompletes() {
        var stroke = ChallengeStroke()
        for index in 0..<5 { #expect(stroke.touch(index) == .advanced) }
        #expect(stroke.touch(5) == .completed)
        #expect(stroke.isComplete)
    }

    @Test func outOfOrderStartsOver() {
        var stroke = ChallengeStroke()
        _ = stroke.touch(0)
        _ = stroke.touch(1)
        #expect(stroke.touch(3) == .mistake)
        #expect(stroke.connected == 0)
    }

    @Test func startingAnywhereButOneIsAMistake() {
        var stroke = ChallengeStroke()
        #expect(stroke.touch(2) == .mistake)
    }

    @Test func afterAMistakeTheStrokeStartsAgainFromOne() {
        var stroke = ChallengeStroke()
        _ = stroke.touch(0)
        _ = stroke.touch(2)
        #expect(stroke.touch(1) == .mistake)
        #expect(stroke.touch(0) == .advanced)
    }

    @Test func passingBackOverConnectedCircleIsFine() {
        var stroke = ChallengeStroke()
        _ = stroke.touch(0)
        _ = stroke.touch(1)
        #expect(stroke.touch(0) == .unchanged)
        #expect(stroke.connected == 2)
    }
}
