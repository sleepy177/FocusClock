import SwiftUI

private struct FocusVerticalDockEdgeKey: EnvironmentKey {
    static let defaultValue: FocusVerticalDockEdge? = nil
}
extension EnvironmentValues {
    var focusVerticalDockEdge: FocusVerticalDockEdge? {
        get { self[FocusVerticalDockEdgeKey.self] }
        set { self[FocusVerticalDockEdgeKey.self] = newValue }
    }
}

/// The OS is the source of truth for a vertical bar. Ordinary phones and
/// tablets still use the same bottom Dock. The condition changes only with
/// OS availability, not with folding or the selected tab, so root state lives.
@available(iOS 27.1, *)
private struct FocusDuoSceneContent: View {
    @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge
    var body: some View {
        ContentView()
            .environment(\.focusVerticalDockEdge, toolbarVerticalEdge.map {
                $0 == .leading ? .leading : .trailing
            })
    }
}

@main
struct FocusClockApp: App {
    @UIApplicationDelegateAdaptor(FocusCompletionNotificationAppDelegate.self)
    private var notificationDelegate

    var body: some Scene {
        WindowGroup {
            if #available(iOS 27.1, *) {
                FocusDuoSceneContent()
            } else {
                ContentView()
            }
        }
    }
}
