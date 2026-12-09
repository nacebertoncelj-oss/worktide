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

    var body: some View {
        #if os(iOS)
        VStack(spacing: 0) {
            BernaTopBar(leading: {
                BernaIconButton(systemImage: "xmark", label: "Keep focusing", action: onCancel)
            })

            VStack(spacing: BernaSpacing.sm) {
                Text("Connect 1 to 6")
                    .font(BernaFont.title)
                    .foregroundStyle(BernaColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(voiceOver ? Self.voiceOverHint : "In one stroke. Lift your finger or miss a number and it starts over.")
                    .font(BernaFont.subheadline)
                    .foregroundStyle(BernaColor.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, BernaSpacing.xxxl)
            .padding(.top, BernaSpacing.lg)

            ChallengeBoardView(radius: BernaSize.controlLarge / 2, numberFont: BernaFont.headline, onComplete: onComplete)
                .padding(BernaSpacing.xxl)
        }
        .background { WorktideBackdrop() }
        #else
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
        #endif
    }

    private static let voiceOverHint = "Find and tap the numbers 1 to 6 in order. A wrong number starts over."
}

/// The six circles and the line through them, placed at random once the board's size is known.
private struct ChallengeBoardView: View {
    let radius: CGFloat
    let numberFont: Font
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
                            number: index + 1, isConnected: index < stroke.connected, numberFont: numberFont,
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
        #if os(iOS)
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
    }
}

private struct ChallengeCircle: View {
    let number: Int
    let isConnected: Bool
    let numberFont: Font
    let animation: Animation?
    /// Pressed with VoiceOver, Switch Control or Voice Control.
    let onPress: () -> Void

    var body: some View {
        ZStack {
            Circle()
                .fill(isConnected ? BernaColor.inverse : BernaColor.fill)
            Circle()
                .strokeBorder(BernaColor.border, lineWidth: 1)
            Text("\(number)")
                .font(numberFont)
                .foregroundStyle(isConnected ? BernaColor.textOnInverse : BernaColor.textPrimary)
        }
        .animation(animation, value: isConnected)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(number)")
        .accessibilityValue(isConnected ? "Connected" : "")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, onPress)
    }
}

/// The line through the connected circles, plus the segment following the finger.
private struct StrokePath: View {
    let board: ChallengeBoard
    let connected: Int
    let finger: CGPoint?

    var body: some View {
        Path { path in
            let points = Array(board.centers.prefix(connected)) + (finger.map { [$0] } ?? [])
            guard let first = points.first else { return }
            path.move(to: first)
            for point in points.dropFirst() { path.addLine(to: point) }
        }
        .stroke(BernaColor.textPrimary, style: StrokeStyle(lineWidth: BernaSpacing.xs, lineCap: .round, lineJoin: .round))
    }
}
