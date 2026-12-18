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
