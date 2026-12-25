import SwiftUI

@main
struct FocusClockApp: App {
    @UIApplicationDelegateAdaptor(FocusCompletionNotificationAppDelegate.self)
    private var notificationDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
