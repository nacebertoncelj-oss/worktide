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
        let settings = AppSettings()
        let store = DayStore(settings: settings, fileURL: DayStore.defaultFileURL)
        _settings = StateObject(wrappedValue: settings)
        _store = StateObject(wrappedValue: store)
        sync = CloudSync.make(for: store)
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
