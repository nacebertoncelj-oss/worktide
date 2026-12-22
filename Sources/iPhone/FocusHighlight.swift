import BernaDesignSystem
import SwiftUI

/// How focus shows the task scheduled now; three options to choose from in Tweaks
/// (Nace, 2026-12-22). Outside focus, and with nothing scheduled now, all three look the same.
enum FocusHighlight: String, CaseIterable, Hashable {
    /// The task on its own large card under the orb, out of its project's list.
    case hero
    /// The task in its place in the list, its row tinted, with a "Now" pill.
    case inPlace
    /// The task's name large under the orb; the lists below are "Up next".
    case timer

    var title: String {
        switch self {
        case .hero: "A · Hero card"
        case .inPlace: "B · In place"
        case .timer: "C · Timer"
        }
    }
}

/// "Now" on a small tinted capsule.
struct NowPill: View {
    @Environment(\.bernaTheme) private var theme

    var body: some View {
        Text("Now")
            .font(BernaFont.footnoteStrong)
            .foregroundStyle(theme.accentText)
            .padding(.horizontal, BernaSpacing.sm)
            .padding(.vertical, BernaSpacing.xxs)
            .background(Capsule().fill(WorktideColor.accentTint))
    }
}

/// "Now · 10:00": the pill and the start time.
struct NowTime: View {
    let start: Double?

    var body: some View {
        HStack(spacing: BernaSpacing.xs) {
            NowPill()
            if let start {
                Text(DayPlan.timeLabel(start))
                    .font(BernaFont.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(BernaColor.textSecondary)
            }
        }
    }
}

/// A: the task scheduled now, lifted out of its list onto a larger card with a soft accent glow.
/// The whole card ticks, as a row does in focus.
struct FocusHeroCard: View {
    let task: PlanTask
    let projectName: String
    let onTick: () -> Void

    @Environment(\.bernaTheme) private var theme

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
            NowTime(start: task.start)
                .padding(.leading, BernaSize.tick + BernaSpacing.md)
        }
        .padding(BernaSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            BernaGlassSurface()
            shape.fill(WorktideColor.accentTint)
            shape.strokeBorder(theme.accent, lineWidth: BernaStroke.hairline)
        }
        .shadow(color: WorktideColor.accentTint, radius: BernaSpacing.xxl)
        .contentShape(shape)
        .onTapGesture(perform: onTick)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(projectName), \(task.title)")
        .accessibilityValue(task.isDone ? "Done, now" : "Not done, now")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onTick() }
    }
}

/// C: the task scheduled now, large and centred under the orb, as what the timer counts for.
/// A tap ticks it.
struct FocusTimerTitle: View {
    let task: PlanTask
    let projectName: String
    let onTick: () -> Void

    var body: some View {
        VStack(spacing: BernaSpacing.sm) {
            Text(projectName)
                .font(BernaFont.footnoteStrong)
                .textCase(.uppercase)
                .foregroundStyle(BernaColor.textSecondary)
                .lineLimit(1)
            Text(task.title)
                .font(BernaFont.display)
                .strikethrough(task.isDone)
                .foregroundStyle(task.isDone ? BernaColor.textTertiary : BernaColor.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: BernaSpacing.sm) {
                BernaTick(isOn: task.isDone, size: BernaSize.tickSmall, isMuted: true)
                NowTime(start: task.start)
            }
        }
        .padding(.horizontal, BernaSpacing.lg)
        .padding(.bottom, BernaSpacing.xl)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTick)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(projectName), \(task.title)")
        .accessibilityValue(task.isDone ? "Done, now" : "Not done, now")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onTick() }
    }
}
