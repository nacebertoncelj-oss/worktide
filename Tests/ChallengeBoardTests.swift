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
