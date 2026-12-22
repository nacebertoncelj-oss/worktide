import BernaDesignSystem
import SwiftUI

/// How strongly focus highlights the task scheduled now, on its own card under the orb; three
/// steps of less highlight to choose from in Tweaks (Nace, 2026-12-22: the hero card, but less).
/// An old stored choice (the earlier options) falls back to the default.
enum FocusHighlight: String, CaseIterable, Hashable {
    /// A faint accent tint and a soft accent edge, no glow; "Now" on a pill.
    case soft = "heroSoft"
    /// The glass of the other cards with a slightly brighter edge; "Now" in accent text.
    case subtle = "heroSubtle"
    /// The same card as the lists; it stands out only by its place and its larger title.
    case minimal = "heroMinimal"

    var title: String {
        switch self {
        case .soft: "Hero 1 · Soft"
        case .subtle: "Hero 2 · Subtle"
        case .minimal: "Hero 3 · Minimal"
        }
    }
}

/// "Now" and the start time, styled by how strong the highlight is.
private struct NowTime: View {
    let start: Double?
    let highlight: FocusHighlight

    @Environment(\.bernaTheme) private var theme

    var body: some View {
        HStack(spacing: BernaSpacing.xs) {
            switch highlight {
            case .soft:
                Text("Now")
                    .font(BernaFont.footnoteStrong)
                    .foregroundStyle(theme.accentText)
                    .padding(.horizontal, BernaSpacing.sm)
                    .padding(.vertical, BernaSpacing.xxs)
                    .background(Capsule().fill(WorktideColor.accentTint))
            case .subtle:
                Text("Now")
                    .font(BernaFont.subheadlineStrong)
                    .foregroundStyle(theme.accentText)
            case .minimal:
                Text("Now")
                    .font(BernaFont.subheadlineStrong)
                    .foregroundStyle(BernaColor.textSecondary)
            }
            if let start {
                Text(DayPlan.timeLabel(start))
                    .font(BernaFont.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(BernaColor.textSecondary)
            }
        }
    }
}

/// The task scheduled now, lifted out of its list onto a larger card under the orb. The whole
/// card ticks, as a row does in focus.
struct FocusHeroCard: View {
    let task: PlanTask
    let projectName: String
    let highlight: FocusHighlight
    let onTick: () -> Void

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BernaSpacing.sm) {
            Text(projectName)
                .font(BernaFont.footnoteStrong)
                .foregroundStyle(BernaColor.textSecondary)
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: BernaSpacing.md) {
                BernaTick(isOn: task.isDone, isMuted: true)
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + BernaSpacing.xs }
                Text(task.title)
                    .font(BernaFont.title)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? BernaColor.textTertiary : BernaColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            NowTime(start: task.start, highlight: highlight)
                .padding(.leading, BernaSize.tick + BernaSpacing.md)
        }
        .padding(BernaSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { background }
        .contentShape(shape)
        .onTapGesture(perform: onTick)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(projectName), \(task.title)")
        .accessibilityValue(task.isDone ? "Done, now" : "Not done, now")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onTick() }
    }

    @ViewBuilder private var background: some View {
        switch highlight {
        case .soft:
            BernaGlassSurface()
            shape.fill(WorktideColor.accentTintFaint)
            shape.strokeBorder(WorktideColor.accentEdgeSoft, lineWidth: BernaStroke.hairline)
        case .subtle:
            BernaGlassSurface()
            shape.strokeBorder(WorktideColor.edgeBright, lineWidth: BernaStroke.hairline)
        case .minimal:
            // As the project cards in focus: their outline only.
            shape.strokeBorder(BernaColor.border, lineWidth: BernaStroke.hairline)
        }
    }
}
