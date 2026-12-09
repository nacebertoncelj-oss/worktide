import BernaDesignSystem
import SwiftUI

/// Sizes that belong to Worktide's Mac window, built from Berna tokens.
enum WorktideMetrics {
    /// The width of a popup over the window, such as New project.
    static let popupWidth = BernaSize.controlLarge * 6
    /// The square board of the challenge that ends focus, as wide as the popup's content.
    static let challengeBoard = popupWidth - 2 * BernaSpacing.lg
    /// The orb in the band at the top: the calm orb keeps its size, focus needs the room to grow.
    static let orb = BernaSize.controlLarge * 2.4 * OrbView.focusGrowth
    /// The room the orb takes in the band's height: its points fill only about 0.6 of its square,
    /// also grown in focus, so the band is lower than the square and the square's empty edge
    /// runs over the band's padding (Nace, 2026-12-08: a quarter lower).
    static let orbBandHeight = orb * 0.75
    /// Height of a task row.
    static let row = BernaSize.controlSmall
    /// A row's highlight sits `rowInset` inside its card, so its corner follows the card's.
    static let rowInset = BernaSpacing.sm
    static let rowRadius = BernaRadius.concentric(in: BernaRadius.xxl, inset: rowInset)
    /// Space between a row's rounded end and its content, so the content clears the corner.
    static let rowPadding = BernaSpacing.sm
    /// The "done" circle of a task in the list, and in a schedule box.
    static let check = BernaSpacing.lg
    static let checkSmall = BernaSpacing.md + BernaSpacing.xxs
    /// The time slot at the end of a task row.
    static let timeSlotHeight = BernaSpacing.xl
    static let timeSlotWidth = BernaSpacing.xxl * 3
    /// The time slot's gap to the row's edges: the same at the end as above and below.
    static let timeSlotInset = (row - timeSlotHeight) / 2
    /// One hour in the schedule: tall enough that a half-hour box holds its title and its
    /// details on two lines, below the grip on its top edge (Nace, 2026-11-17; it was 56 pt).
    static let hour = BernaSize.controlMedium * 2 + BernaSpacing.sm
    /// Room for the hour labels at the schedule's leading edge.
    static let hourGutter = BernaSize.controlLarge
    /// The least width of the tasks column.
    static let tasksMinWidth = BernaSize.controlSmall * 9
    /// Dragged this close to an even split, the handle between the columns snaps to it.
    static let splitSnapDistance = BernaSpacing.lg
    /// The least the schedule needs beside it.
    static let scheduleMinWidth = BernaSize.controlMedium * 10
    static let windowMinHeight = BernaSize.controlLarge * 10
    /// The window's size on first launch: both columns at a comfortable width, the whole day visible.
    static let windowWidth = BernaSize.controlLarge * 21
    static let windowHeight = BernaSize.controlLarge * 17
    static let settingsWidth = BernaSize.controlLarge * 9
    /// Gap between tasks that stand side by side in the schedule.
    static let overlapGap = BernaSpacing.xs
}
