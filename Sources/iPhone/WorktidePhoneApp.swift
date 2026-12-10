import BernaDesignSystem
import SwiftUI

/// Registers for pushes, so iCloud can tell the phone at once that the Mac changed something.
final class WorktidePhoneAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        application.registerForRemoteNotifications()
        return true
    }
}

@main
struct WorktidePhoneApp: App {
    @UIApplicationDelegateAdaptor(WorktidePhoneAppDelegate.self) private var appDelegate
    @StateObject private var settings: AppSettings
    @StateObject private var store: DayStore
    @StateObject private var shield: FocusShield
    @Environment(\.scenePhase) private var scenePhase
    private let sync: CloudSync?

    init() {
        let settings = AppSettings()
        #if DEBUG
        // App Store screenshots: a made-up day in memory, nothing synced.
        let isDemo = CommandLine.arguments.contains("-demo")
        #else
        let isDemo = false
        #endif
        let store = DayStore(settings: settings, fileURL: isDemo ? nil : DayStore.defaultFileURL)
        #if DEBUG
        if isDemo { store.showDemo() }
        #endif
        _settings = StateObject(wrappedValue: settings)
        _store = StateObject(wrappedValue: store)
        // The app lock follows focus from the store, so it also follows a change iCloud brings
        // while no view is drawn (the app alive in the background).
        let shield = FocusShield()
        _shield = StateObject(wrappedValue: shield)
        store.onFocusChange = { [weak shield] isFocusing in shield?.focusChanged(isFocusing) }
        shield.setLocked(store.isFocusing)
        sync = isDemo ? nil : CloudSync.make(for: store)
        store.sync = sync
        #if DEBUG
        // UI tests only: the challenge cannot be drawn from a test, so a test ends focus this way.
        if CommandLine.arguments.contains("-endFocus") { store.endFocus() }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            TodayView()
                .modifier(FocusLock())
                .environmentObject(shield)
                .environmentObject(store)
                .bernaTheme(.worktide)
                .worktideLaunch()
                // The phone app is dark only (Nace, 2026-11-15), whatever the phone is set to.
                .preferredColorScheme(.dark)
                // Left on the desk over midnight, the phone goes on to the new day by itself.
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                    store.startNewDay()
                }
                .onChange(of: scenePhase, initial: true) { _, phase in
                    // The phone lies on the desk and shows the day: the screen stays on.
                    UIApplication.shared.isIdleTimerDisabled = phase == .active
                    if phase == .active {
                        shield.setLocked(store.isFocusing)
                        store.moveUnfinishedToToday()
                        store.showToday()
                        // And whatever the Mac changed meanwhile.
                        store.sync?.fetchNow()
                    }
                }
        }
    }
}
