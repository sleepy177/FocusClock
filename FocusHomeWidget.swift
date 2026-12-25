import SwiftUI
import WidgetKit

struct FocusHomeWidget: Widget {
    static let kind = "FocusClockStartWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: FocusStartTimelineProvider()) { entry in
            FocusStartWidgetView(snapshot: entry.snapshot, date: entry.date, availability: entry.availability)
        }
        .configurationDisplayName("开始计时")
        .description("在共享计时数据可用时，从主屏幕开始或暂停专注。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct FocusStartEntry: TimelineEntry {
    let date: Date
    let snapshot: FocusWidgetSnapshot
    let availability: FocusWidgetRenderAvailability
}

private struct FocusStartTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusStartEntry {
        let sample = FocusWidgetRenderSnapshot.placeholder()
        return FocusStartEntry(date: Date(), snapshot: sample.snapshot, availability: sample.availability)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusStartEntry) -> Void) {
        let render = context.isPreview ? FocusWidgetRenderSnapshot.placeholder() : FocusWidgetSharedStore.readForRender()
        completion(FocusStartEntry(date: Date(), snapshot: render.snapshot, availability: render.availability))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusStartEntry>) -> Void) {
        let now = Date()
        let render = FocusWidgetSharedStore.readForRender()
        let snapshot = render.snapshot
        var entries = [FocusStartEntry(date: now, snapshot: snapshot, availability: render.availability)]
        if snapshot.isRunning, snapshot.modeRaw == "countdown",
           let end = snapshot.endDate, end > now {
            entries.append(FocusStartEntry(date: end, snapshot: snapshot, availability: render.availability))
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(15 * 60))))
    }
}

private struct FocusStartWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let snapshot: FocusWidgetSnapshot
    let date: Date
    let availability: FocusWidgetRenderAvailability

    private var tint: Color { Color(hex: snapshot.colorHex) ?? .blue }
    private var active: Bool { snapshot.isRunning || snapshot.isPaused }
    private var countdownExpired: Bool {
        snapshot.hasExpiredCountdown(at: max(date, Date()))
    }
    private var statusTitle: String {
        if self.countdownExpired { return snapshot.localized("已完成", "Completed", "완료", "完了", "Завершено") }
        if snapshot.isPaused { return snapshot.localized("已暂停", "Paused", "일시 정지", "一時停止", "Пауза") }
        if snapshot.isRunning { return snapshot.localized("专注中", "Focusing", "집중 중", "集中中", "В фокусе") }
        return snapshot.localized("准备开始", "Ready", "시작 준비", "開始できます", "Готово к старту")
    }

    var body: some View {
        Group {
            if !FocusWidgetSharedStore.isSharedContainerAvailable || availability == .noSharedContainer {
                FocusWidgetFallbackControls(snapshot: snapshot)
            } else if availability == .unreadable {
                FocusWidgetUnreadableData(snapshot: snapshot)
            } else if family != .systemSmall {
                mediumLayout
            } else {
                smallLayout
            }
        }
        .padding(family == .systemSmall ? 14 : 18)
        .containerBackground(for: .widget) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.background)
                .overlay(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(tint.opacity(0.16), lineWidth: 1)
                }
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(statusTitle)
                .font(.caption.weight(.medium))
                .foregroundStyle(active ? focusReadableAccent(for: tint, colorScheme: colorScheme) : .secondary)
            Spacer(minLength: 8)
            timer
                .privacySensitive()
                .font(.system(size: 31, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.65)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 10)
            actionButton
        }
    }

    private var mediumLayout: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 7) {
                Text(statusTitle)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(active ? focusReadableAccent(for: tint, colorScheme: colorScheme) : .secondary)
                timer
                    .privacySensitive()
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.65)
                    .lineLimit(1)
                Text(snapshot.title)
                    .privacySensitive()
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            actionButton
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        if countdownExpired {
            Button(intent: EndFocusWidgetIntent(snapshot: snapshot)) {
                Label(snapshot.localized("完成并同步", "Complete & sync", "완료 및 동기화", "完了して同期", "Завершить и синхронизировать"), systemImage: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(focusContrastForeground(for: tint, colorScheme: colorScheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(tint, in: Capsule())
            }
            .buttonStyle(.plain)
        } else if active {
            HStack(spacing: 7) {
                Button(intent: ToggleFocusWidgetIntent(snapshot: snapshot)) {
                    Label(snapshot.isPaused ? snapshot.localized("继续", "Resume", "계속", "再開", "Продолжить") : snapshot.localized("暂停", "Pause", "일시 정지", "一時停止", "Пауза"), systemImage: snapshot.isPaused ? "play.fill" : "pause.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(tint.opacity(0.13), in: Capsule())
                }
                .buttonStyle(.plain)
                Button(intent: EndFocusWidgetIntent(snapshot: snapshot)) {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(focusReadableAccent(for: .red, colorScheme: colorScheme))
                        .frame(width: 38, height: 38)
                        .background(Color.red.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(snapshot.localized("结束专注", "End focus", "집중 종료", "集中を終了", "Завершить фокус"))
            }
        } else {
            Button(intent: StartDisplayedFocusWidgetIntent(snapshot: snapshot)) {
                Label(snapshot.localized("开始计时", "Start focus", "집중 시작", "集中を開始", "Начать фокус"), systemImage: "play.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(focusContrastForeground(for: tint, colorScheme: colorScheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(tint, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var timer: some View {
        if snapshot.isRunning, snapshot.modeRaw == "countdown" {
            if let interval = FocusCountdownDisplayClock.interval(until: snapshot.endDate) {
                Text(timerInterval: interval, countsDown: true).monospacedDigit()
            } else {
                Text("00:00").monospacedDigit()
            }
        } else if snapshot.isRunning, snapshot.modeRaw == "stopwatch", let start = snapshot.startDate {
            Text(start, style: .timer).monospacedDigit()
        } else {
            let seconds = snapshot.isPaused ? snapshot.frozenSeconds : (snapshot.modeRaw == "countdown" ? snapshot.totalSeconds : 0)
            Text(formatClock(seconds)).monospacedDigit()
        }
    }

    private func formatClock(_ seconds: Int) -> String {
        let value = max(0, seconds)
        let hours = value / 3600
        let minutes = (value % 3600) / 60
        let remainder = value % 60
        return hours > 0 ? String(format: "%02d:%02d:%02d", hours, minutes, remainder) : String(format: "%02d:%02d", minutes, remainder)
    }
}

private extension Color {
    init?(hex: String) {
        let value = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard value.count == 6, let number = UInt64(value, radix: 16) else { return nil }
        self.init(red: Double((number >> 16) & 0xFF) / 255, green: Double((number >> 8) & 0xFF) / 255, blue: Double(number & 0xFF) / 255)
    }
}

/// The App Group can be stripped by free sideload signing. Do not render a
/// fake timer in that case. These intents still execute in the real app
/// process using its local persisted timer; state can be seen in the app and
/// a permitted Live Activity. A normally signed widget stays fully live.
struct FocusWidgetFallbackControls: View {
    @Environment(\.colorScheme) private var colorScheme
    let snapshot: FocusWidgetSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(snapshot.localized("共享数据不可用", "Shared data unavailable", "공유 데이터 사용 불가", "共有データを利用できません", "Общие данные недоступны"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
            Text(snapshot.localized("在 App 查看计时；系统允许时可用灵动岛", "View the timer in the app, or in Dynamic Island if available.", "앱에서 확인하거나 가능한 경우 Dynamic Island를 이용하세요.", "アプリで確認。利用可能な場合はDynamic Islandでも表示できます。", "Проверяйте таймер в приложении или Dynamic Island, если он доступен."))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                Button(intent: StartFocusWidgetIntent()) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(focusContrastForeground(for: .blue, colorScheme: colorScheme))
                        .frame(width: 34, height: 34)
                        .background(Color.blue, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(snapshot.localized("开始专注", "Start focus", "집중 시작", "集中を開始", "Начать фокус"))
                Button(intent: ToggleFocusWidgetIntent(currentFallback: true)) {
                    Image(systemName: "playpause.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 34, height: 34)
                        .background(Color.primary.opacity(0.09), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(snapshot.localized("暂停或继续", "Pause or resume", "일시 정지 또는 계속", "一時停止または再開", "Пауза или продолжить"))
                Button(intent: EndFocusWidgetIntent(currentFallback: true)) {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(focusReadableAccent(for: .red, colorScheme: colorScheme))
                        .frame(width: 34, height: 34)
                        .background(Color.red.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(snapshot.localized("结束专注", "End focus", "집중 종료", "集中を終了", "Завершить фокус"))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

/// The user's real store is not readable. Do not offer a fake idle clock
/// or start/pause buttons that cannot accept an exact owner.
struct FocusWidgetUnreadableData: View {
    let snapshot: FocusWidgetSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "clock.badge.exclamationmark")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(snapshot.localized("计时数据暂不可用", "Timer data unavailable", "타이머 데이터 사용 불가", "タイマー情報を利用できません", "Данные таймера недоступны"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text(snapshot.localized("打开知序后重试", "Open Zhixu and try again.", "Zhixu를 열고 다시 시도하세요.", "知序を開いて再試行してください。", "Откройте Zhixu и повторите попытку."))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
