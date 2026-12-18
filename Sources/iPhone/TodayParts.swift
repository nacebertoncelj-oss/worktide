import BernaDesignSystem
import SwiftUI

/// The orb, floating on the mist with no card behind it.
struct OrbBand: View {
    @EnvironmentObject private var store: DayStore

    var body: some View {
        // In focus the orb draws how long focus has run with its own points; there is no date
        // (Nace, 2026-12-07: "B3").
        TimelineView(.everyMinute) { context in
            let time = focusTime(since: store.focusStart, at: context.date)
            OrbView(
                doneCount: store.doneCount, side: PhoneMetrics.orb, isActive: store.isFocusing, digits: time
            )
            .accessibilityValue(time.map { "Focus \($0)" } ?? "")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, BernaSpacing.sm)
        // No card: the orb floats on the mist (Nace, 2026-11-15).
    }
}

/// While the examples are there: one tap clears them (Nace, 2026-12-08). They also go by
/// themselves with the user's first own task or project.
struct ExamplesRow: View {
    @EnvironmentObject private var store: DayStore
    @Environment(\.bernaTheme) private var theme

    var body: some View {
        HStack(spacing: BernaSpacing.sm) {
            Text("These are examples")
                .font(BernaFont.subheadline)
                .foregroundStyle(BernaColor.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Clear") {
                withAnimation(phoneMotion(BernaMotion.standard)) { store.clearExamples() }
            }
            .font(BernaFont.subheadlineStrong)
            .foregroundStyle(theme.accentText)
            .buttonStyle(.plain)
            .frame(minHeight: BernaSize.controlMedium)
            .contentShape(Rectangle())
            .accessibilityLabel("Clear examples")
        }
        .padding(.horizontal, BernaSpacing.lg)
    }
}
