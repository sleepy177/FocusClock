import AppIntents
import ActivityKit
import Foundation
import WidgetKit

struct StartFocusWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "开始专注"
    static var description = IntentDescription("直接从桌面启动计时，并同步灵动岛与 App。")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.start()
        return .result()
    }
}

struct ToggleFocusWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "暂停或继续"
    static var description = IntentDescription("直接从桌面暂停或继续计时。")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        await FocusWidgetIntentController.toggle()
        return .result()
    }
}

private enum FocusWidgetIntentController {
    static func start() async {
        var snapshot = FocusWidgetSharedStore.load()
        let now = Date()
        let expiredCountdown = snapshot.isRunning &&
            snapshot.modeRaw == "countdown" &&
            (snapshot.endDate.map { $0 <= now } ?? false)
        guard (!snapshot.isRunning && !snapshot.isPaused) || expiredCountdown else { return }


        let duration = max(60, snapshot.totalSeconds)
        let isCountdown = snapshot.modeRaw != "stopwatch"
        snapshot.modeRaw = isCountdown ? "countdown" : "stopwatch"
        snapshot.isRunning = true
        snapshot.isPaused = false
        snapshot.totalSeconds = duration
        snapshot.endDate = isCountdown ? now.addingTimeInterval(TimeInterval(duration)) : nil
        snapshot.startDate = isCountdown ? nil : now
        snapshot.frozenSeconds = duration
        snapshot.isFocusSession = true
        snapshot.updatedAt = now

        FocusWidgetSharedStore.save(snapshot)
        FocusWidgetSharedStore.postCommand("sync")
        WidgetCenter.shared.reloadAllTimelines()
        await FocusWidgetActivityBridge.publish(snapshot, startIfMissing: true)
    }

    static func toggle() async {
        var snapshot = FocusWidgetSharedStore.load()
        let now = Date()

        if snapshot.isRunning, snapshot.modeRaw == "countdown",
           let end = snapshot.endDate, end <= now {
            // Let the app reconcile and record a naturally completed session.
            FocusWidgetSharedStore.postCommand("sync")
            WidgetCenter.shared.reloadAllTimelines()
            return
        }

        if !snapshot.isRunning && !snapshot.isPaused {
            await start()
            return
        }

        if snapshot.isRunning {
            if snapshot.modeRaw == "countdown", let end = snapshot.endDate {
                snapshot.frozenSeconds = max(0, Int(ceil(end.timeIntervalSince(now))))
            } else if let start = snapshot.startDate {
                snapshot.frozenSeconds = max(0, Int(now.timeIntervalSince(start)))
            }
            snapshot.isRunning = false
            snapshot.isPaused = true
            snapshot.endDate = nil
            snapshot.startDate = nil
        } else {
            if snapshot.modeRaw == "countdown" {
                snapshot.endDate = now.addingTimeInterval(TimeInterval(max(0, snapshot.frozenSeconds)))
            } else {
                snapshot.startDate = now.addingTimeInterval(-TimeInterval(max(0, snapshot.frozenSeconds)))
            }
            snapshot.isRunning = true
            snapshot.isPaused = false
        }

        snapshot.updatedAt = now
        FocusWidgetSharedStore.save(snapshot)
        FocusWidgetSharedStore.postCommand("sync")
        WidgetCenter.shared.reloadAllTimelines()
        await FocusWidgetActivityBridge.publish(snapshot, startIfMissing: snapshot.isRunning)
    }
}

private enum FocusWidgetActivityBridge {
    static func publish(_ snapshot: FocusWidgetSnapshot, startIfMissing: Bool) async {
        guard #available(iOS 16.2, *),
              ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let state = FocusActivityAttributes.ContentState(
            modeRaw: snapshot.modeRaw,
            title: snapshot.title,
            colorHex: snapshot.colorHex,
            isPaused: snapshot.isPaused,
            isCompleted: false,
            totalSeconds: snapshot.totalSeconds,
            endDate: snapshot.isPaused ? nil : snapshot.endDate,
            startDate: snapshot.isPaused ? nil : snapshot.startDate,
            frozenSeconds: snapshot.frozenSeconds,
            langRaw: snapshot.languageRaw ?? "zh-Hans"
        )
        let content = ActivityContent(state: state, staleDate: snapshot.isPaused ? nil : snapshot.endDate)

        if let activity = Activity<FocusActivityAttributes>.activities.first {
            await activity.update(content)
        } else if startIfMissing && snapshot.isRunning {
            let attributes = FocusActivityAttributes(sessionID: UUID().uuidString)
            do {
                _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
            } catch {
                // The shared timer state remains valid even if Live Activities are disabled.
            }
        }
    }
}
