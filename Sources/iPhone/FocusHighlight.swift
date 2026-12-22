import BernaDesignSystem
import SwiftUI

/// How strongly focus highlights the task scheduled now, on its own card under the orb; three
/// steps of less highlight to choose from in Tweaks (Nace, 2026-12-22: the hero card, but less).
/// An old stored choice (the earlier options) falls back to the default.
enum FocusHighlight: String, CaseIterable, Hashable {
    /// Focus as before the hero card: the task on now stays in its project's list, no highlight;
    /// to compare with the hero cards (Nace, 2026-12-22).
    case original
    /// A faint accent tint and a soft accent edge, no glow.
    case soft = "heroSoft"
    /// The glass of the other cards with a slightly brighter edge.
    case subtle = "heroSubtle"
    /// The same card as the lists; it stands out only by its place.
    case minimal = "heroMinimal"

    var title: String {
        switch self {
        case .original: "Original"
        case .soft: "Hero 1 · Soft"
        case .subtle: "Hero 2 · Subtle"
        case .minimal: "Hero 3 · Minimal"
        }
    }
}

/// The task scheduled now, lifted out of its list onto its own card under the orb. Its tick, name
/// and time are a focus row's, no bigger (Nace, 2026-12-22); only the card's place and its
/// highlight set it apart. The whole card ticks, as a row does in focus.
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
            HStack(spacing: BernaSpacing.md) {
                TaskCheck(isDone: task.isDone, isFocus: true)
                Text(task.title)
                    .font(TodayTaskRow.titleFont)
                    .strikethrough(task.isDone)
                    .foregroundStyle(TodayTaskRow.titleColor(isDone: task.isDone, inFocus: true))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .layoutPriority(1)
                if let start = task.start {
                    TaskTime(start: start, mark: .now, isFocus: true)
                }
            }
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
        case .original:
            // Not shown: with Original the task stays in its list.
            EmptyView()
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
