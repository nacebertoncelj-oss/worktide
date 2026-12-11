import SwiftUI

/// Temporary (Nace, 2026-12-11): the options for the light look, switched in Settings › Trial
/// so Nace can compare them in the app and choose. Once chosen, the others and this file go.
enum LightTrial {
    /// The orb band in the light look.
    enum Band: String, CaseIterable, Identifiable {
        case current = "Now", black = "Black", light = "Light"
        var id: Self { self }
    }

    /// "Add task" at the end of each card.
    enum AddTask: String, CaseIterable, Identifiable {
        case current = "Now", accentPlus = "Blue +", grey = "Grey"
        var id: Self { self }
    }

    /// The "…" menu of a project.
    enum RowMenu: String, CaseIterable, Identifiable {
        case current = "Blue", grey = "Grey"
        var id: Self { self }
    }

    /// How a card stands off the window in the light look.
    enum CardEdge: String, CaseIterable, Identifiable {
        case current = "Now", border = "Border", shadow = "Shadow", darkerBackdrop = "Darker"
        var id: Self { self }
    }

    /// The drag grip (≡) at the start of each task row.
    enum Grips: String, CaseIterable, Identifiable {
        case always = "Always", hover = "On hover"
        var id: Self { self }
    }
}
