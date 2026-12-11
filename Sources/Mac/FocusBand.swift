import BernaDesignSystem
import SwiftUI

/// The band at the top: the orb and how far the day is, on glass like the cards (Mist look,
/// Nace, 2026-11-15; it was black before).
struct FocusBand: View {
    @EnvironmentObject private var store: DayStore
    /// "End focus" asks for the challenge first (Nace, 2026-12-09: a harder exit on both).
    let onEndFocus: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("trialBand") private var trialBand = LightTrial.Band.current
    /// The note at focus start that the phone's apps lock too; its id, so an older one's timer
    /// does not hide a newer one.
    @State private var note: UUID?

    /// Long enough to read the note in comfort.
    static let noteTime = Duration.seconds(7)
    static let noteText = "Your iPhone apps stay locked while you’re in focus."

    var body: some View {
        HStack(spacing: BernaSpacing.lg) {
            // In focus the orb draws how long focus has run, as on the phone (B3).
            TimelineView(.everyMinute) { context in
                let time = store.focusStart.map {
                    Duration.seconds(max(0, context.date.timeIntervalSince($0))).formatted(.time(pattern: .hourMinute))
                }
                OrbView(doneCount: store.doneCount, side: WorktideMetrics.orb, isActive: store.isFocusing, digits: time)
                    .accessibilityValue(time.map { "Focus \($0)" } ?? "")
            }
            .frame(width: WorktideMetrics.orb, height: WorktideMetrics.orbBandHeight)
            // Trial "Light": the orb keeps its black, on a tile of its own.
            .background {
                if isLightBand {
                    RoundedRectangle(cornerRadius: BernaRadius.xl, style: .continuous)
                        .fill(BernaColor.background)
                        .environment(\.colorScheme, .dark)
                }
            }

            VStack(alignment: .leading, spacing: BernaSpacing.xxs) {
                if store.isLoading {
                    BernaSkeleton(width: WorktideMetrics.timeSlotWidth * 2, height: BernaSpacing.lg)
                } else {
                    Text("\(store.doneCount) of \(store.dayTasks.count) tasks done")
                        .font(BernaFont.subheadlineStrong)
                        .monospacedDigit()
                        .foregroundStyle(BernaColor.textPrimary)
                        .contentTransition(.numericText())
                        .animation(BernaMotion.standard, value: store.doneCount)
                        .animation(BernaMotion.standard, value: store.dayTasks.count)
                }
                Text("Each finished task moves the orb one stage.")
                    .font(BernaFont.caption)
                    .foregroundStyle(BernaColor.textSecondary)
            }

            Spacer(minLength: BernaSpacing.lg)

            // Every focus start on the Mac also locks the apps chosen on the phone (Nace).
            if note != nil {
                Text(Self.noteText)
                    .font(BernaFont.subheadline)
                    .foregroundStyle(BernaColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, BernaSpacing.xl)
                    .padding(.vertical, BernaSpacing.xs)
                    .frame(minHeight: BernaSize.controlMedium)
                    .bernaFloating(in: Capsule())
                    .onTapGesture { withAnimation(noteMotion) { note = nil } }
                    .transition(reduceMotion ? BernaTransition.fade : BernaTransition.pop)
            }

            // Focus is one state for the Mac and the phone.
            Button(store.isFocusing ? "End focus" : "Start focus") {
                if store.isFocusing { onEndFocus() } else { store.startFocus() }
            }
            .buttonStyle(.berna(store.isFocusing ? .secondary : .primary, size: .small))
        }
        .padding(.leading, BernaSpacing.sm)
        .padding(.trailing, BernaSpacing.xl)
        .padding(.vertical, BernaSpacing.sm)
        .background {
            BernaGlassSurface()
            // Trial "Black": the band black in the light look too.
            if isLight, trialBand == .black {
                RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous).fill(BernaColor.background)
            }
        }
        // Trial "Light": the band's text follows the light look; otherwise the band is dark.
        .environment(\.colorScheme, isLightBand ? .light : .dark)
        // Only for focus that begins now, not one already on at launch; gone when focus ends.
        .onChange(of: store.isFocusing) { _, isFocusing in
            if isFocusing, store.focusIsFresh() {
                showNote()
            } else if !isFocusing {
                withAnimation(noteMotion) { note = nil }
            }
        }
    }

    private var isLight: Bool { colorScheme == .light }
    private var isLightBand: Bool { isLight && trialBand == .light }

    private var noteMotion: Animation? { reduceMotion ? nil : BernaMotion.standard }

    /// Once focus has settled, the note comes in, then goes by itself.
    private func showNote() {
        let id = UUID()
        Task {
            if !reduceMotion { try? await Task.sleep(for: .seconds(BernaMotion.standardDuration * 2)) }
            guard store.isFocusing else { return }
            withAnimation(noteMotion) { note = id }
            AccessibilityNotification.Announcement(Self.noteText).post()
            try? await Task.sleep(for: voiceOver ? Self.noteTime * 3 : Self.noteTime)
            if note == id { withAnimation(noteMotion) { note = nil } }
        }
    }
}

/// The challenge that ends focus, as a popup over the window like New project. Esc, "Keep
/// focusing" or a click on the dimmed window closes it, and focus goes on.
struct ChallengePopup: View {
    @EnvironmentObject private var store: DayStore
    @Binding var isShown: Bool

    var body: some View {
        ZStack {
            BernaColor.scrim
                .ignoresSafeArea()
                .onTapGesture(perform: close)

            // The card fades away by itself on success (look "A"), then the dimmed window goes.
            ChallengeView(onComplete: endFocus, onCancel: close)
                // VoiceOver stays in the popup, not in the dimmed window behind it.
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isModal)
        }
    }

    private func close() {
        withAnimation(BernaMotion.standard) { isShown = false }
    }

    private func endFocus() {
        close()
        store.endFocus()
    }
}
