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

/// What was just done, and "Undo", floating where the focus button is.
struct UndoBar: View {
    let message: String
    let onUndo: () -> Void

    @Environment(\.bernaTheme) private var theme

    var body: some View {
        HStack(spacing: BernaSpacing.md) {
            Text(message)
                .font(BernaFont.subheadline)
                .foregroundStyle(BernaColor.textSecondary)
            Button("Undo", action: onUndo)
                .font(BernaFont.subheadlineStrong)
                .foregroundStyle(theme.accentText)
                .buttonStyle(.plain)
        }
        .padding(.horizontal, BernaSpacing.xl)
        .padding(.vertical, BernaSpacing.xs)
        .frame(minHeight: BernaSize.controlMedium)
        .bernaFloating(in: Capsule())
    }
}

/// At focus start, when apps lock: UndoBar's capsule without an action, above "End focus".
struct LockBanner: View {
    static let text = "Other apps stay locked while you’re in focus."
    let onTap: () -> Void

    var body: some View {
        Text(Self.text)
            .font(BernaFont.subheadline)
            .foregroundStyle(BernaColor.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, BernaSpacing.xl)
            .padding(.vertical, BernaSpacing.xs)
            .frame(minHeight: BernaSize.controlMedium)
            .bernaFloating(in: Capsule())
            .onTapGesture(perform: onTap)
    }
}
