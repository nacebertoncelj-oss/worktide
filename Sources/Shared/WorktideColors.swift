import BernaDesignSystem
import SwiftUI

extension BernaTheme {
    /// Worktide's accent: blue.
    static let worktide = BernaTheme(
        accent: Color(light: 0x2756D9, dark: 0x5B8CFF),
        accentText: Color(light: 0x2048BF, dark: 0x8AB0FF),
        // The dark accent is light, so what stands on it is black there.
        onAccent: Color(light: 0xFFFFFF, dark: 0x000000)
    )
}

enum WorktideColor {
    /// Fill of the schedule box of the task happening now.
    static let accentTint = Color(light: 0x2756D9, lightAlpha: 0.08, dark: 0x5B8CFF, darkAlpha: 0.16)
    /// Focus on the phone, "Active task" Soft styles: the faint tint and the soft edge of the
    /// active task's row (as the earlier Hero 1 · Soft card, Nace, 2026-12-22).
    static let accentTintFaint = Color(light: 0x2756D9, lightAlpha: 0.04, dark: 0x5B8CFF, darkAlpha: 0.08)
    static let accentEdgeSoft = Color(light: 0x2756D9, lightAlpha: 0.30, dark: 0x5B8CFF, darkAlpha: 0.40)
}
