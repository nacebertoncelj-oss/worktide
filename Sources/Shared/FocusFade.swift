import BernaDesignSystem
import SwiftUI

/// The way into focus and out of it, on the phone and the Mac (Nace, 2026-12-08; Berna
/// "Mode change: a sequence"). The orb and its time keep their own motion.
enum FocusSequence {
    /// What is for editing ("Add task", "+", empty projects) leaves quickly going into focus,
    /// before the cards move over it, and comes back coming out once the cards have made room.
    static func controls(isFocusing: Bool, reduceMotion: Bool) -> Animation? {
        guard !reduceMotion else { return nil }
        return isFocusing ? BernaMotion.standard : BernaMotion.standard.delay(BernaMotion.standardDuration * 2)
    }

    /// The cards step back one after another from the top, once the editing things are gone;
    /// coming out of focus they change first.
    static func card(_ index: Int, isFocusing: Bool, reduceMotion: Bool) -> Animation? {
        guard !reduceMotion else { return nil }
        let delay = (isFocusing ? BernaMotion.standardDuration : 0) + BernaMotion.stagger * Double(index)
        return BernaMotion.calm.delay(delay)
    }
}

extension Text {
    /// Text that changes colour going into focus: the two colours fade into each other. A colour
    /// change animated on the text itself makes it vanish halfway (seen on the phone, 2026-12-08;
    /// Berna "Mode change: a sequence").
    func focusFade(_ isFocus: Bool, normal: Color, focus: Color) -> some View {
        foregroundStyle(normal)
            .opacity(isFocus ? 0 : 1)
            .overlay(alignment: .topLeading) {
                foregroundStyle(focus).opacity(isFocus ? 1 : 0)
            }
    }
}
