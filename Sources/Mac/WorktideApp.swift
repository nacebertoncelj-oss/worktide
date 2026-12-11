import BernaDesignSystem
import SwiftUI

/// Registers for pushes, so iCloud can tell the Mac at once that the phone changed something.
final class WorktideAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.registerForRemoteNotifications()
    }
}

@main
struct WorktideApp: App {
    @NSApplicationDelegateAdaptor(WorktideAppDelegate.self) private var appDelegate
    @StateObject private var settings: AppSettings
    @StateObject private var store: DayStore
    private let sync: CloudSync?

    init() {
        #if DEBUG
        // Screenshots and checks: a made-up day in memory, nothing synced, and settings and focus
        // kept apart from the real ones.
        let isDemo = CommandLine.arguments.contains("-demo")
        #else
        let isDemo = false
        #endif
        let settings = isDemo ? AppSettings(defaults: UserDefaults(suiteName: "demo")!) : AppSettings()
        let store = DayStore(settings: settings, fileURL: isDemo ? nil : DayStore.defaultFileURL)
        #if DEBUG
        if isDemo { store.showDemo() }
        #endif
        _settings = StateObject(wrappedValue: settings)
        _store = StateObject(wrappedValue: store)
        sync = isDemo ? nil : CloudSync.make(for: store)
        store.sync = sync
    }

    var body: some Scene {
        WindowGroup {
            PlanningView()
                .environmentObject(store)
                .environmentObject(settings)
                .bernaTheme(.worktide)
                .worktideLaunch()
                .preferredColorScheme(settings.appearance.colorScheme)
        }
        .defaultSize(width: WorktideMetrics.windowWidth, height: WorktideMetrics.windowHeight)
        .commands { WorktideCommands(store: store) }

        Settings {
            SettingsView()
                .environmentObject(settings)
                .bernaTheme(.worktide)
                .preferredColorScheme(settings.appearance.colorScheme)
        }
    }
}

extension AppSettings.Appearance {
    /// `nil` follows the system.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
