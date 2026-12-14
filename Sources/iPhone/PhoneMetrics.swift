import BernaDesignSystem
import SwiftUI

/// `animation`, or none under Reduce Motion.
func phoneMotion(_ animation: Animation) -> Animation? {
    UIAccessibility.isReduceMotionEnabled ? nil : animation
}

/// How long focus has run at `date`, as "0:42"; `nil` outside focus.
func focusTime(since start: Date?, at date: Date) -> String? {
    guard let start else { return nil }
    return Duration.seconds(max(0, date.timeIntervalSince(start))).formatted(.time(pattern: .hourMinute))
}

/// Sizes that belong to the phone screen, built from Berna tokens.
enum PhoneMetrics {
    /// About a third smaller than before (Nace, 2026-12-07), so the phone on the desk shows more
    /// of the day; the frame also holds the orb grown for focus.
    static let orb = BernaSize.controlLarge * 3.5 * OrbView.focusGrowth
    /// Where the list's box starts under the orb: the list's top fade lies over the room the orb
    /// keeps around itself, so the heading starts just under the orb, also the orb grown for
    /// focus (Nace, 2026-12-07).
    static let band = orb - listFade - BernaSpacing.lg
    /// How long "Undo" stays after a tick or a delete.
    static let undoTime = Duration.seconds(4)
    /// The lock banner waits for the focus sequence to settle (`BernaMotion.calm`, 0.6 s).
    static let bannerDelay = BernaMotion.standardDuration * 2
    /// How long the list's fade is at the top and bottom edges.
    static let listFade = BernaSpacing.huge
    /// The tick box, one size in and out of focus.
    static let check = BernaSpacing.xl
    /// Where a row's text starts, past its tick.
    static let textInset = BernaSpacing.lg + BernaSize.icon + BernaSpacing.md
    /// The "Delete" and "Tomorrow" a swipe uncovers.
    static let deleteWidth = BernaSize.controlLarge + BernaSpacing.xxl
    /// The gap a field being typed in keeps above the keyboard: the list's fade while typing.
    static let typingGap = BernaSpacing.lg
}
