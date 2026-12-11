import BernaDesignSystem
import SwiftUI

/// The band at the top: the orb and how far the day is, on glass like the cards (Mist look,
/// Nace, 2026-11-15; it was black before), light in the light look (2026-12-11).
struct FocusBand: View {
    @EnvironmentObject private var store: DayStore
    /// "End focus" asks for the challenge first (Nace, 2026-12-09: a harder exit on both).
    let onEndFocus: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: BernaSpacing.lg) {
            // In focus the orb draws how long focus has run, as on the phone (B3).
            TimelineView(.everyMinute) { context in
                let time = store.focusStart.map {
                    Duration.seconds(max(0, context.date.timeIntervalSince($0))).formatted(.time(pattern: .hourMinute))
                }
                // In the light look the orb is drawn in dark ink: its light would not show on the band.
                OrbView(doneCount: store.doneCount, side: WorktideMetrics.orb, isActive: store.isFocusing, digits: time, isInk: isLight)
                    .accessibilityValue(time.map { "Focus \($0)" } ?? "")
            }
            .frame(width: WorktideMetrics.orb, height: WorktideMetrics.orbBandHeight)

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

            // Focus on the Mac also locks the apps chosen on the phone: said beside the button
            // for as long as focus runs (Nace, 2026-12-11: look "B").
            if store.isFocusing {
                Label("iPhone apps locked", systemImage: "lock.iphone")
                    .font(BernaFont.footnote)
                    .foregroundStyle(BernaColor.textTertiary)
                    .transition(BernaTransition.fade)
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
            // The glass's white edge does not show on the light backdrop: a thin edge of its own
            // there, as clear as the edge in the dark look (Nace, 2026-12-11).
            if isLight {
                RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous)
                    .strokeBorder(BernaColor.border, lineWidth: 1)
            }
        }
    }

    /// The band follows the window's look (Nace, 2026-12-11: light in the light look).
    private var isLight: Bool { colorScheme == .light }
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
