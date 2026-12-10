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
    /// Temporary: which look of the challenge to try (Nace, 2026-12-10, picks one).
    @AppStorage("challengeLook") private var look = ChallengeLook.now
    @State private var connected = 0
    #endif

    var body: some View {
        #if os(iOS)
        Group {
            switch look {
            case .now: nowLook
            case .glass: glassLook
            case .stars: starsLook
            case .reflect: reflectLook
            }
        }
        .background { WorktideBackdrop() }
        // Temporary: the switch between the looks.
        .safeAreaInset(edge: .top, spacing: BernaSpacing.sm) {
            Picker("Look", selection: $look) {
                ForEach(ChallengeLook.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, BernaSpacing.lg)
        }
        .id(look)
        #else
        macBody
        #endif
    }

    #if os(iOS)
    /// The look until now, for comparison.
    private var nowLook: some View {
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
    }

    /// A · Glass: a plain question, glass circles, the next number marked, progress below,
    /// and staying is the main button.
    private var glassLook: some View {
        VStack(spacing: BernaSpacing.lg) {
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
            .padding(.top, BernaSpacing.xl)

            ChallengeBoardView(
                radius: BernaSize.controlLarge / 2, numberFont: BernaFont.headline, look: .glass,
                onProgress: { connected = $0 }, onComplete: onComplete
            )
            .padding(.horizontal, BernaSpacing.xxl)

            ChallengeProgress(connected: connected)

            Button("Keep focusing", action: onCancel)
                .buttonStyle(.berna(.primary))
                .padding(.horizontal, BernaSpacing.xxl)
                .padding(.bottom, BernaSpacing.lg)
        }
    }

    /// B · Stars: the circles are stars on the night sky; the stroke draws a constellation.
    /// Quiet words, the board takes the whole screen.
    private var starsLook: some View {
        VStack(spacing: 0) {
            BernaTopBar(leading: {
                BernaIconButton(systemImage: "xmark", label: "Keep focusing", action: onCancel)
            })
            Text(voiceOver ? Self.voiceOverHint : "Trace the stars from 1 to 6 to end focus.")
                .font(BernaFont.subheadline)
                .foregroundStyle(BernaColor.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, BernaSpacing.xxxl)
                .padding(.top, BernaSpacing.lg)

            ChallengeBoardView(
                radius: BernaSize.controlLarge / 2, numberFont: BernaFont.subheadlineStrong, look: .stars,
                onComplete: onComplete
            )
            .padding(BernaSpacing.xxl)

            Text("Lift your finger and the stars go out.")
                .font(BernaFont.footnote)
                .foregroundStyle(BernaColor.textTertiary)
                .padding(.bottom, BernaSpacing.lg)
                .accessibilityHidden(voiceOver)
        }
    }

    /// C · Reflect: first what focus has given so far, so the choice is a conscious one; the
    /// board on a card, staying is the main button.
    private var reflectLook: some View {
        VStack(spacing: BernaSpacing.lg) {
            BernaTopBar(leading: {
                BernaIconButton(systemImage: "xmark", label: "Keep focusing", action: onCancel)
            })
            FocusSoFar()

            ChallengeBoardView(
                radius: BernaSize.controlLarge / 2, numberFont: BernaFont.headline, look: .reflect,
                onComplete: onComplete
            )
            .padding(BernaSpacing.lg)
            .bernaFloating(in: RoundedRectangle(cornerRadius: BernaRadius.xl, style: .continuous))
            .padding(.horizontal, BernaSpacing.xl)

            Text(voiceOver ? Self.voiceOverHint : "To end focus, connect 1 to 6 in one stroke.")
                .font(BernaFont.footnote)
                .foregroundStyle(BernaColor.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, BernaSpacing.xxxl)

            Button("Keep focusing", action: onCancel)
                .buttonStyle(.berna(.primary))
                .padding(.horizontal, BernaSpacing.xxl)
                .padding(.bottom, BernaSpacing.lg)
        }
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
    var look: ChallengeLook = .now
    var onProgress: (Int) -> Void = { _ in }
    let onComplete: () -> Void

    @Environment(\.bernaTheme) private var theme

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var board: ChallengeBoard?
    @State private var stroke = ChallengeStroke()
    @State private var fingerLocation: CGPoint?
    @State private var mistakeCount = 0

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if let board {
                    StrokePath(board: board, connected: stroke.connected, finger: fingerLocation, look: look)
                        .accessibilityHidden(true)
                    ForEach(board.centers.indices, id: \.self) { index in
                        ChallengeCircle(
                            number: index + 1, isConnected: index < stroke.connected,
                            isNext: index == stroke.connected, numberFont: numberFont, look: look,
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
        // A miss shakes the board in the new looks, so the start-over is seen, not only felt.
        .modifier(Shake(count: look == .now || reduceMotion ? 0 : mistakeCount, distance: radius / 4))
        .animation(reduceMotion || look == .now ? nil : BernaMotion.standard, value: mistakeCount)
        .onChange(of: stroke.connected) { _, connected in onProgress(connected) }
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
    /// The number to reach next: marked in look A.
    let isNext: Bool
    let numberFont: Font
    let look: ChallengeLook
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
        switch look {
        case .now:
            ZStack {
                Circle()
                    .fill(isConnected ? BernaColor.inverse : BernaColor.fill)
                Circle()
                    .strokeBorder(BernaColor.border, lineWidth: 1)
                Text("\(number)")
                    .font(numberFont)
                    .foregroundStyle(isConnected ? BernaColor.textOnInverse : BernaColor.textPrimary)
            }
        case .glass:
            Text("\(number)")
                .font(numberFont)
                .foregroundStyle(isConnected ? theme.onAccent : BernaColor.textPrimary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { if isConnected { Circle().fill(theme.accent) } }
                .bernaFloating(in: Circle())
                // The next number to reach: a ring, so the eye knows where to go.
                .overlay { Circle().strokeBorder(theme.accent, lineWidth: isNext ? 2 : 0) }
        case .stars:
            // A small star; the finger target stays the full circle.
            GeometryReader { proxy in
                let side = proxy.size.width
                ZStack {
                    Circle()
                        .fill(isConnected ? BernaColor.textPrimary : BernaColor.textSecondary)
                        .frame(width: side / 3, height: side / 3)
                        .shadow(color: isConnected ? theme.accent : .clear, radius: side / 4)
                        .scaleEffect(isConnected ? 1.4 : 1)
                    Text("\(number)")
                        .font(numberFont)
                        .foregroundStyle(isConnected ? BernaColor.textPrimary : BernaColor.textSecondary)
                        .offset(y: -side / 2)
                }
                .frame(width: side, height: side)
            }
        case .reflect:
            ZStack {
                Circle()
                    .fill(isConnected ? theme.accent : BernaColor.fill)
                Text("\(number)")
                    .font(numberFont)
                    .foregroundStyle(isConnected ? theme.onAccent : BernaColor.textPrimary)
            }
        }
    }
}

/// The line through the connected circles, plus the segment following the finger.
private struct StrokePath: View {
    let board: ChallengeBoard
    let connected: Int
    let finger: CGPoint?
    var look: ChallengeLook = .now

    @Environment(\.bernaTheme) private var theme

    var body: some View {
        let path = Path { path in
            let points = Array(board.centers.prefix(connected)) + (finger.map { [$0] } ?? [])
            guard let first = points.first else { return }
            path.move(to: first)
            for point in points.dropFirst() { path.addLine(to: point) }
        }
        switch look {
        case .now:
            path.stroke(BernaColor.textPrimary, style: style(BernaSpacing.xs))
        case .glass, .reflect:
            path.stroke(theme.accent, style: style(BernaSpacing.xs))
        case .stars:
            // A fine glowing line, as a constellation is drawn.
            path.stroke(BernaColor.textSecondary, style: style(BernaSpacing.xxs))
                .shadow(color: theme.accent, radius: BernaSpacing.sm)
        }
    }

    private func style(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }
}

/// Temporary: the looks of the challenge to choose from (Nace, 2026-12-10).
enum ChallengeLook: String, CaseIterable {
    case now = "Now", glass = "A", stars = "B", reflect = "C"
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
/// Six marks under the board in look A: how far the stroke has come.
private struct ChallengeProgress: View {
    let connected: Int
    @Environment(\.bernaTheme) private var theme

    var body: some View {
        HStack(spacing: BernaSpacing.xs) {
            ForEach(0 ..< ChallengeBoard.circleCount, id: \.self) { index in
                Capsule()
                    .fill(index < connected ? theme.accent : BernaColor.fill)
                    .frame(width: BernaSpacing.lg, height: BernaSpacing.xxs)
            }
        }
        .animation(BernaMotion.fast, value: connected)
        .accessibilityHidden(true)
    }
}

/// Look C's header: how long focus has run and how many tasks are left.
private struct FocusSoFar: View {
    @EnvironmentObject private var store: DayStore

    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(spacing: BernaSpacing.xs) {
                Text(duration(at: context.date))
                    .font(BernaFont.display)
                    .foregroundStyle(BernaColor.textPrimary)
                    .monospacedDigit()
                Text(detail)
                    .font(BernaFont.subheadline)
                    .foregroundStyle(BernaColor.textSecondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func duration(at now: Date) -> String {
        let minutes = max(0, Int(now.timeIntervalSince(store.focusStart ?? now) / 60))
        return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h \(minutes % 60) min"
    }

    private var detail: String {
        let left = store.dayTasks.filter { !$0.isDone }.count
        let tasks = left == 1 ? "1 task left" : "\(left) tasks left"
        return "in focus so far · \(tasks)"
    }
}
#endif
