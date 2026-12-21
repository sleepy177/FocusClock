import WidgetKit
import SwiftUI

@main
struct FocusWidgetBundle: WidgetBundle {
    var body: some Widget {
        FocusHomeWidget()
        if #available(iOS 16.2, *) {
            FocusLiveActivityWidget()
        }
    }
}
