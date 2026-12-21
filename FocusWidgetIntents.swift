import AppIntents
import Foundation

struct StartFocusWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "开始专注"
    static var description = IntentDescription("打开 FocusClock 并开始当前计时。")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        FocusWidgetSharedStore.postCommand("start")
        return .result()
    }
}

struct ToggleFocusWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "暂停或继续"
    static var description = IntentDescription("打开 FocusClock 并暂停或继续当前计时。")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        FocusWidgetSharedStore.postCommand("toggle")
        return .result()
    }
}
