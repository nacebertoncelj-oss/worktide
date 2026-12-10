import BernaDesignSystem
import SwiftUI

/// The way out of focus, on the phone and the Mac (taken from Still Focused): connect circles 1 to
/// 6 in one stroke. A wrong circle or a lifted finger (a released mouse button) starts it over. No
/// time limit. With VoiceOver the circles are buttons pressed in order, by the same rule.
///
/// The phone shows it as a whole screen, the Mac as a popup's content; the board is the same.
struct ChallengeView: View {
    let onComplete: () -> Void
    let onCancel: () -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    #if os(iOS)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var connected = 0
    /// Done: the screen fades away over the list, calmly, as focus itself changes.
    @State private var isLeaving = false
    #endif

    var body: some View {
        #if os(iOS)
        phoneBody
            .background { WorktideBackdrop() }
            .opacity(isLeaving ? 0 : 1)
            .scaleEffect(isLeaving ? 1.04 : 1)
        #else
        macBody
        #endif
    }

    #if os(iOS)
    /// A plain question, glass circles with the next number marked, and progress that fills as
    /// the stroke goes (Nace, 2026-12-10: look "A" of three). The circles are the main action, so
    /// they sit lowest, in the thumb's reach; "Keep focusing" is the close button at the top.
    private var phoneBody: some View {
        VStack(spacing: 0) {
            BernaTopBar(leading: {
                BernaIconButton(systemImage: "xmark", label: "Keep focusing", action: onCancel)
            })

            // The words and the progress, centred in the space above the circles.
            Spacer(minLength: BernaSpacing.lg)

            VStack(spacing: BernaSpacing.sm) {
                Text("End focus?")
                    .font(BernaFont.display)
                    .foregroundStyle(BernaColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(voiceOver ? Self.voiceOverHint : "Connect 1 to 6 in one stroke.")
                    .font(BernaFont.subheadline)
                    .foregroundStyle(BernaColor.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, BernaSpacing.xxxl)

            ChallengeProgress(connected: connected)
                .padding(.top, BernaSpacing.xl)

            Spacer(minLength: BernaSpacing.xl)

            // About a fifth shorter than the whole rest of the screen it took before (Nace).
            ChallengeBoardView(
                radius: BernaSize.controlLarge / 2, numberFont: BernaFont.headline,
                onProgress: { connected = $0 }, onComplete: leave
            )
            .containerRelativeFrame(.vertical) { height, _ in height / 2 }
            .padding(.horizontal, BernaSpacing.xxl)
            .padding(.bottom, BernaSpacing.xl)
        }
    }
    /// Fades the screen away, then focus ends; at once with Reduce Motion.
    private func leave() {
        guard !reduceMotion else { return onComplete() }
        withAnimation(BernaMotion.calm) { isLeaving = true } completion: { onComplete() }
    }
    #else
    private var macBody: some View {
        VStack(alignment: .leading, spacing: BernaSpacing.md) {
            VStack(alignment: .leading, spacing: BernaSpacing.xxs) {
                Text("Connect 1 to 6")
                    .font(BernaFont.subheadlineStrong)
                    .foregroundStyle(BernaColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(voiceOver ? Self.voiceOverHint : "In one drag. Let go or miss a number and it starts over.")
                    .font(BernaFont.footnote)
                    .foregroundStyle(BernaColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ChallengeBoardView(radius: BernaSize.controlMedium / 2, numberFont: BernaFont.subheadlineStrong, onComplete: onComplete)
                .frame(width: WorktideMetrics.challengeBoard, height: WorktideMetrics.challengeBoard)
                .background(BernaColor.fill, in: RoundedRectangle(cornerRadius: BernaRadius.lg, style: .continuous))
                .bernaClickPointer()

            HStack {
                Spacer()
                Button("Keep focusing", action: onCancel)
                    .buttonStyle(.berna(.ghost, size: .compact))
                    .keyboardShortcut(.cancelAction)
                    // First for VoiceOver, as the phone's close button is (spec 3).
                    .accessibilitySortPriority(1)
            }
        }
    }
    #endif

    private static let voiceOverHint = "Find and tap the numbers 1 to 6 in order. A wrong number starts over."
}

/// The six circles and the line through them, placed at random once the board's size is known.
private struct ChallengeBoardView: View {
    let radius: CGFloat
    let numberFont: Font
    var onProgress: (Int) -> Void = { _ in }
    let onComplete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var board: ChallengeBoard?
    @State private var stroke = ChallengeStroke()
    @State private var fingerLocation: CGPoint?
    @State private var mistakeCount = 0

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if let board {
                    StrokePath(board: board, connected: stroke.connected, finger: fingerLocation)
                        .accessibilityHidden(true)
                    ForEach(board.centers.indices, id: \.self) { index in
                        ChallengeCircle(
                            number: index + 1, isConnected: index < stroke.connected,
                            isNext: index == stroke.connected, numberFont: numberFont,
                            animation: reduceMotion ? nil : BernaMotion.fast
                        ) { touch(index, at: nil) }
                            .frame(width: radius * 2, height: radius * 2)
                            .position(board.centers[index])
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .contentShape(Rectangle())
            .gesture(strokeGesture)
            .onAppear { placeCircles(in: proxy.size) }
        }
        .onChange(of: stroke.connected) { _, connected in onProgress(connected) }
        #if os(iOS)
        // A miss shakes the board, so the start-over is seen, not only felt.
        .modifier(Shake(count: reduceMotion ? 0 : mistakeCount, distance: radius / 4))
        .animation(reduceMotion ? nil : BernaMotion.standard, value: mistakeCount)
        .sensoryFeedback(.error, trigger: mistakeCount)
        .sensoryFeedback(.success, trigger: stroke.isComplete) { _, isComplete in isComplete }
        #endif
    }

    private var strokeGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard let board, !stroke.isComplete else { return }
                fingerLocation = stroke.connected > 0 ? value.location : nil
                guard let index = board.circle(at: value.location) else { return }
                touch(index, at: value.location)
            }
            .onEnded { _ in
                if !stroke.isComplete { startOver(countsAsMistake: stroke.connected > 0) }
            }
    }

    /// A circle touched by the stroke, or pressed with VoiceOver (`location` is then `nil`).
    private func touch(_ index: Int, at location: CGPoint?) {
        switch stroke.touch(index) {
        case .advanced:
            fingerLocation = location
            AccessibilityNotification.Announcement("\(stroke.connected) of \(ChallengeBoard.circleCount)").post()
        case .completed:
            fingerLocation = nil
            AccessibilityNotification.Announcement("Focus ended.").post()
            // A moment to see the whole line; none with Reduce Motion.
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0 : BernaMotion.standardDuration), execute: onComplete)
        case .mistake:
            startOver()
            AccessibilityNotification.Announcement("Wrong number. Start again from 1.").post()
        case .unchanged:
            break
        }
    }

    private func startOver(countsAsMistake: Bool = true) {
        withAnimation(reduceMotion ? nil : BernaMotion.fast) {
            stroke.reset()
            fingerLocation = nil
        }
        if countsAsMistake { mistakeCount += 1 }
    }

    private func placeCircles(in size: CGSize) {
        guard board == nil, size.width > 0, size.height > 0 else { return }
        var generator = SystemRandomNumberGenerator()
        board = .random(in: size, radius: radius, minimumGap: BernaSpacing.lg, using: &generator)
        #if DEBUG
        // App Store screenshots (`-demoChallenge 3`): a stroke already part of the way.
        let arguments = CommandLine.arguments
        if let at = arguments.firstIndex(of: "-demoChallenge"), at + 1 < arguments.count,
           let count = Int(arguments[at + 1]), let board {
            for index in 0 ..< min(count, ChallengeBoard.circleCount - 1) { _ = stroke.touch(index) }
            let from = board.centers[stroke.connected - 1], to = board.centers[stroke.connected]
            fingerLocation = CGPoint(x: from.x + (to.x - from.x) * 0.6, y: from.y + (to.y - from.y) * 0.6)
        }
        #endif
    }
}

private struct ChallengeCircle: View {
    let number: Int
    let isConnected: Bool
    /// The number to reach next: marked on the phone.
    let isNext: Bool
    let numberFont: Font
    let animation: Animation?

    @Environment(\.bernaTheme) private var theme
    /// Pressed with VoiceOver, Switch Control or Voice Control.
    let onPress: () -> Void

    var body: some View {
        face
            .animation(animation, value: isConnected)
            .animation(animation, value: isNext)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(number)")
            .accessibilityValue(isConnected ? "Connected" : "")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, onPress)
    }

    @ViewBuilder
    private var face: some View {
        #if os(iOS)
        Text("\(number)")
            .font(numberFont)
            .foregroundStyle(isConnected ? theme.onAccent : BernaColor.textPrimary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { if isConnected { Circle().fill(theme.accent) } }
            .bernaFloating(in: Circle())
            // The next number to reach: a ring, so the eye knows where to go.
            .overlay { Circle().strokeBorder(theme.accent, lineWidth: isNext ? 2 : 0) }
        #else
        ZStack {
            Circle()
                .fill(isConnected ? BernaColor.inverse : BernaColor.fill)
            Circle()
                .strokeBorder(BernaColor.border, lineWidth: 1)
            Text("\(number)")
                .font(numberFont)
                .foregroundStyle(isConnected ? BernaColor.textOnInverse : BernaColor.textPrimary)
        }
        #endif
    }
}

/// The line through the connected circles, plus the segment following the finger.
private struct StrokePath: View {
    let board: ChallengeBoard
    let connected: Int
    let finger: CGPoint?

    @Environment(\.bernaTheme) private var theme

    var body: some View {
        Path { path in
            let points = Array(board.centers.prefix(connected)) + (finger.map { [$0] } ?? [])
            guard let first = points.first else { return }
            path.move(to: first)
            for point in points.dropFirst() { path.addLine(to: point) }
        }
        #if os(iOS)
        .stroke(theme.accent, style: StrokeStyle(lineWidth: BernaSpacing.xs, lineCap: .round, lineJoin: .round))
        #else
        .stroke(BernaColor.textPrimary, style: StrokeStyle(lineWidth: BernaSpacing.xs, lineCap: .round, lineJoin: .round))
        #endif
    }
}

/// A shake to the side, once per miss: at whole counts it rests in place.
private struct Shake: GeometryEffect {
    var animatableData: CGFloat
    let distance: CGFloat

    init(count: Int, distance: CGFloat) {
        animatableData = CGFloat(count)
        self.distance = distance
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: distance * sin(animatableData * .pi * 6), y: 0))
    }
}

#if os(iOS)
/// Six marks under the board: how far the stroke has come.
private struct ChallengeProgress: View {
    let connected: Int
    @Environment(\.bernaTheme) private var theme

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Wide and thick enough to be seen filling: each new mark pops (Nace: satisfying).
        HStack(spacing: BernaSpacing.sm) {
            ForEach(0 ..< ChallengeBoard.circleCount, id: \.self) { index in
                Capsule()
                    .fill(index < connected ? theme.accent : BernaColor.fill)
                    .frame(width: BernaSpacing.xxl, height: BernaSpacing.sm)
                    .scaleEffect(index == connected - 1 && !reduceMotion ? 1.15 : 1)
                    .shadow(color: index < connected ? theme.accent : .clear, radius: BernaSpacing.xs)
            }
        }
        .animation(reduceMotion ? nil : BernaMotion.standard, value: connected)
        .accessibilityHidden(true)
    }
}

#endif
