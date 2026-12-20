import Foundation

#if canImport(ActivityKit)
import ActivityKit

/// 灵动岛 / 锁屏实时活动共享数据模型。
/// 在 Xcode / XcodeGen 中同时加入主 App 和 Widget Extension 两个 Target。
@available(iOS 16.2, *)
struct FocusActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// "countdown" 或 "stopwatch"
        var modeRaw: String
        var title: String
        var colorHex: String
        var isPaused: Bool
        var isCompleted: Bool
        var totalSeconds: Int
        /// 倒计时进行中时的目标结束时间（用于系统原生逐秒倒数）
        var endDate: Date?
        /// 正计时进行中时的等效起始时间（now - 已走秒数，用于系统原生逐秒正数）
        var startDate: Date?
        /// 暂停或结束时的定格秒数
        var frozenSeconds: Int
        /// App 当前语言标识（"zh-Hans", "en", "ko", "ja", "ru"），让灵动岛同步多语言
        var langRaw: String = "zh-Hans"
    }
    
    var sessionID: String
}
#endif
