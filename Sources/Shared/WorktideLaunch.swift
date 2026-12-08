import BernaDesignSystem
import SwiftUI

/// Worktide's launch: Berna's Ripple (the circle thumps, three rings ripple out and stay, then
/// the rings fly off and the circle opens into the app), with one thing of its own: the tick
/// draws itself again. For that the mark is drawn from its parts instead of the logo image.
/// Keep the numbers equal to Ripple in the package (`BernaLaunch.swift`).
///
/// The static launch screen shows the circle and the tick (`LaunchLogo`), so the mark starts
/// from exactly that.
enum WorktideLaunch {
    static let timing = BernaStagedLaunchTiming(intro: 1.05, exit: 0.6)
}

extension View {
    /// Worktide's launch animation, on black: the mark is light.
    func worktideLaunch() -> some View {
        bernaLaunch(background: .black, tint: .white, timing: WorktideLaunch.timing) { WorktideLaunchMark(stage: $0) }
    }
}

struct WorktideLaunchMark: View {
    let stage: BernaLaunchStage

    /// The mark's own measures (from the logo file), in points.
    private enum Mark {
        static let core: CGFloat = 24.48
        /// Radius and opacity of each ring, inner to outer.
        static let rings: [(radius: CGFloat, opacity: Double)] = [(37.15, 0.32), (50.11, 0.18), (63.94, 0.08)]
        static let tickWidth: CGFloat = 5.04
        /// Large enough for the circle to run off every edge of a phone or a Mac window.
        static let openScale: CGFloat = 80
    }

    @State private var coreScale: CGFloat = 1
    @State private var tickEnd: CGFloat = 1
    @State private var tickOpacity: Double = 1
    /// Each ring's size against the circle, and how visible it is.
    @State private var ringScale: [CGFloat] = [1, 1, 1]
    @State private var ringOpacity: [Double] = [0, 0, 0]
    @State private var isOpen = false
    @State private var discOpacity: Double = 1

    var body: some View {
        ZStack {
            ForEach(Mark.rings.indices, id: \.self) { index in
                Circle()
                    .fill(.white)
                    .frame(width: Mark.core * 2, height: Mark.core * 2)
                    .scaleEffect(ringScale[index])
                    .opacity(ringOpacity[index])
            }

            // The circle: a hole in the cover with a white disc on it. The disc fades as the hole
            // grows, so the circle turns into a window onto the app.
            ZStack {
                Circle().blendMode(.destinationOut)
                Circle().fill(.white).opacity(discOpacity)
            }
            .frame(width: Mark.core * 2, height: Mark.core * 2)
            .scaleEffect(isOpen ? Mark.openScale : coreScale)

            Tick()
                .trim(from: 0, to: tickEnd)
                .stroke(.black, style: StrokeStyle(lineWidth: Mark.tickWidth, lineCap: .round, lineJoin: .round))
                .frame(width: Mark.core * 2, height: Mark.core * 2)
                .scaleEffect(coreScale)
                .opacity(tickOpacity)
        }
        .onChange(of: stage) { _, stage in
            switch stage {
            case .rest: break
            case .intro: intro()
            case .exit: exit()
            }
        }
    }

    private func intro() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.45)) { coreScale = 0.86 }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.5).delay(0.12)) { coreScale = 1 }
        tickEnd = 0
        withAnimation(.easeOut(duration: 0.4).delay(0.18)) { tickEnd = 1 }
        for (index, ring) in Mark.rings.enumerated() {
            // Each ring leaves a little after the one inside it, and overshoots like a ripple.
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62).delay(0.12 + Double(index) * 0.11)) {
                ringScale[index] = ring.radius / Mark.core
                ringOpacity[index] = ring.opacity
            }
        }
    }

    /// The rings fly off, outer first, and the circle opens into the app: the hole grows while
    /// its white disc fades.
    private func exit() {
        let duration = WorktideLaunch.timing.exit
        for index in Mark.rings.indices {
            withAnimation(.easeIn(duration: 0.4).delay(Double(Mark.rings.count - 1 - index) * 0.04)) {
                ringScale[index] = 12
                ringOpacity[index] = 0
            }
        }
        withAnimation(.easeOut(duration: 0.12)) { tickOpacity = 0 }
        withAnimation(.easeIn(duration: duration)) { isOpen = true }
        withAnimation(.easeOut(duration: duration * 0.45)) { discOpacity = 0 }
    }

    /// The logo's tick, in the circle's own square.
    private struct Tick: Shape {
        func path(in rect: CGRect) -> Path {
            // Points of the logo file, relative to the circle (centre 86.4, radius 24.48).
            let unit = rect.width / (Mark.core * 2)
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: rect.midX + (x - 86.4) * unit, y: rect.midY + (y - 86.4) * unit)
            }
            var path = Path()
            path.move(to: point(75.3187, 86.9039))
            path.addLine(to: point(82.8741, 94.9631))
            path.addLine(to: point(97.4814, 78.8447))
            return path
        }
    }
}
