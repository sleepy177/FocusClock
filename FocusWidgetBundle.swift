import WidgetKit
import SwiftUI

@main
struct FocusWidgetBundle: WidgetBundle {
    var body: some Widget {
        FocusTodayWidget()
        FocusHomeWidget()
        if #available(iOS 16.2, *) {
            FocusLiveActivityWidget()
        }
    }
}
