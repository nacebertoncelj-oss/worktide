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
    /// Focus on the phone, Hero 1: the faint tint and soft edge of the task-now card.
    static let accentTintFaint = Color(light: 0x2756D9, lightAlpha: 0.04, dark: 0x5B8CFF, darkAlpha: 0.08)
    static let accentEdgeSoft = Color(light: 0x2756D9, lightAlpha: 0.30, dark: 0x5B8CFF, darkAlpha: 0.40)
    /// Focus on the phone, Hero 2: an edge a little brighter than `BernaColor.border`.
    static let edgeBright = Color(light: 0x000000, lightAlpha: 0.12, dark: 0xFFFFFF, darkAlpha: 0.26)
}
