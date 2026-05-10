import SwiftUI
import SwiftData
import UserNotifications
import AppKit

// MARK: - App Delegate
// Handles activation after NSApp is fully initialised.

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Make the process a regular foreground app so the window becomes key
        // and accepts keyboard input. Needed when launched via `swift run`.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - Notification Delegate
// Ensures notifications are shown as banners even while the app is in the foreground.

private final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}

// MARK: - App Entry Point

@main
struct TodoTestApp: App {

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// Retained for the lifetime of the app so the delegate is not deallocated.
    private let notificationDelegate = NotificationDelegate()

    init() {
        // UNUserNotificationCenter requires a proper .app bundle with a bundle
        // identifier. Guard here so the app doesn't crash when run as a raw
        // executable (e.g. `swift run`). Run via Xcode to enable notifications.
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().delegate = notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        // SwiftData: creates and injects the ModelContainer automatically.
        .modelContainer(for: TodoItem.self)
        .defaultSize(width: 480, height: 620)
        // Remove the default File > New menu item — not needed for this app.
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}
