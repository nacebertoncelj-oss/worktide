import Foundation

/// What the user chose in Settings. Kept in the app's preferences.
@MainActor
final class AppSettings: ObservableObject {
    /// Dark first; light only by choice in Settings, never from the system (Nace, 2026-12-11).
    enum Appearance: String, CaseIterable, Identifiable {
        case dark, light
        var id: Self { self }
    }

    /// The schedule's first and last hour.
    @Published var dayStart: Double { didSet { defaults.set(dayStart, forKey: "dayStart") } }
    @Published var dayEnd: Double { didSet { defaults.set(dayEnd, forKey: "dayEnd") } }
    /// Length of a new task, in hours.
    @Published var defaultTaskLength: Double { didSet { defaults.set(defaultTaskLength, forKey: "defaultTaskLength") } }
    /// Unfinished tasks of earlier days move to today.
    @Published var movesUnfinishedToToday: Bool { didSet { defaults.set(movesUnfinishedToToday, forKey: "movesUnfinishedToToday") } }
    @Published var appearance: Appearance { didSet { defaults.set(appearance.rawValue, forKey: "appearance") } }

    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        dayStart = defaults.object(forKey: "dayStart") as? Double ?? 8
        dayEnd = defaults.object(forKey: "dayEnd") as? Double ?? 18
        defaultTaskLength = defaults.object(forKey: "defaultTaskLength") as? Double ?? 1
        movesUnfinishedToToday = defaults.object(forKey: "movesUnfinishedToToday") as? Bool ?? true
        appearance = defaults.string(forKey: "appearance").flatMap(Appearance.init) ?? .dark
    }

    var hours: DayHours { DayHours(first: dayStart, last: dayEnd) }
}
