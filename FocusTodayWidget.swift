import SwiftUI
import WidgetKit

struct FocusTodayWidget: Widget {
    static let kind = "FocusClockTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: FocusTodayTimelineProvider()) { entry in
            FocusTodayWidgetView(snapshot: entry.snapshot, date: entry.date, availability: entry.availability)
        }
        .configurationDisplayName("今日专注时长")
        .description("查看今日累计专注时长；共享数据可用时包含正在进行的专注。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct FocusTodayEntry: TimelineEntry {
    let date: Date
    let snapshot: FocusWidgetSnapshot
    let availability: FocusWidgetRenderAvailability
}

private struct FocusTodayTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusTodayEntry {
        let sample = FocusWidgetRenderSnapshot.placeholder()
        return FocusTodayEntry(date: Date(), snapshot: sample.snapshot, availability: sample.availability)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusTodayEntry) -> Void) {
        let render = context.isPreview ? FocusWidgetRenderSnapshot.placeholder() : FocusWidgetSharedStore.readForRender()
        completion(FocusTodayEntry(date: Date(), snapshot: render.snapshot, availability: render.availability))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusTodayEntry>) -> Void) {
        let now = Date()
        let render = FocusWidgetSharedStore.readForRender()
        let snapshot = render.snapshot
        var dates: Set<Date> = [now]
        if snapshot.isRunning, snapshot.modeRaw == "countdown", let end = snapshot.endDate, end > now {
            dates.insert(end)
        }
        // Midnight must recalculate the completed-time baseline; the system
        // clock otherwise updates the active display without refresh traffic.
        if let midnight = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now)) {
            dates.insert(midnight)
        }
        let entries = dates.sorted().map { FocusTodayEntry(date: $0, snapshot: snapshot, availability: render.availability) }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(15 * 60))))
    }
}

private struct FocusTodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let snapshot: FocusWidgetSnapshot
    let date: Date
    let availability: FocusWidgetRenderAvailability

    private var tint: Color { Color(hex: snapshot.colorHex) ?? .blue }
    var body: some View {
        let now = date
        let clock = snapshot.todayClock(at: now)
        Group {
            if !FocusWidgetSharedStore.isSharedContainerAvailable || availability == .noSharedContainer {
                FocusWidgetFallbackControls(snapshot: snapshot)
            } else if availability == .unreadable {
                FocusWidgetUnreadableData(snapshot: snapshot)
            } else if family != .systemSmall {
                HStack(alignment: .center, spacing: 14) {
                    valueBlock(clock: clock)
                    Spacer(minLength: 0)
                    actionButton(now: now)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(snapshot.localized("今日专注", "Today", "오늘 집중", "今日の集中", "Фокус сегодня"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    valueBlock(clock: clock)
                    actionButton(now: now)
                    Spacer(minLength: 0)
                    Text(snapshot.isRunning && !snapshot.hasExpiredCountdown(at: now) && (snapshot.isFocusSession ?? true) ? snapshot.localized("正在累计", "Counting", "기록 중", "計測中", "Идёт подсчёт") : snapshot.localized("累计时长", "Total focus", "총 집중 시간", "合計集中時間", "Всего фокуса"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .containerBackground(for: .widget) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.background)
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(tint.opacity(0.16), lineWidth: 1)
                }
        }
    }

    @ViewBuilder
    private func actionButton(now: Date) -> some View {
        let countdownExpired = snapshot.hasExpiredCountdown(at: now)
        if countdownExpired {
            Button(intent: EndFocusWidgetIntent(snapshot: snapshot)) {
                Label(snapshot.localized("完成并同步", "Complete & sync", "완료 및 동기화", "完了して同期", "Завершить и синхронизировать"), systemImage: "checkmark")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(focusContrastForeground(for: tint, colorScheme: colorScheme))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(tint, in: Capsule())
            }
            .buttonStyle(.plain)
        } else if snapshot.isRunning || snapshot.isPaused {
            HStack(spacing: 7) {
                Button(intent: ToggleFocusWidgetIntent(snapshot: snapshot)) {
                    Label(snapshot.isPaused ? snapshot.localized("继续", "Resume", "계속", "再開", "Продолжить") : snapshot.localized("暂停", "Pause", "일시 정지", "一時停止", "Пауза"), systemImage: snapshot.isPaused ? "play.fill" : "pause.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(tint.opacity(0.13), in: Capsule())
                }
                .buttonStyle(.plain)
                Button(intent: EndFocusWidgetIntent(snapshot: snapshot)) {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(focusReadableAccent(for: .red, colorScheme: colorScheme))
                        .frame(width: 34, height: 34)
                        .background(Color.red.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(snapshot.localized("结束专注", "End focus", "집중 종료", "集中を終了", "Завершить фокус"))
            }
        } else {
            Button(intent: StartDisplayedFocusWidgetIntent(snapshot: snapshot)) {
                Label(snapshot.localized("开始专注", "Start focus", "집중 시작", "集中を開始", "Начать фокус"), systemImage: "play.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(focusContrastForeground(for: tint, colorScheme: colorScheme))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(tint, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func clockText(_ clock: FocusTodayClock) -> some View {
        switch clock {
        case .fixed(let total): Text(formatDuration(total))
        case .countdown(let start, let end): Text(timerInterval: start...end, countsDown: false)
        case .stopwatch(let start): Text(start, style: .timer)
        }
    }

    private func valueBlock(clock: FocusTodayClock) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            clockText(clock)
                .privacySensitive()
                .font(.system(size: family == .systemSmall ? 29 : 36, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.62)
                .lineLimit(1)
                .monospacedDigit()
                .foregroundStyle(.primary)
            if family == .systemMedium {
                Text(snapshot.localized("今日专注时长", "Today’s focus", "오늘 집중 시간", "今日の集中時間", "Фокус за сегодня"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let minutes = max(0, seconds) / 60
        let hours = minutes / 60
        let remainder = minutes % 60
        if hours > 0 {
            return snapshot.localized("\(hours)小时\(remainder)分", "\(hours)h \(remainder)m", "\(hours)시간 \(remainder)분", "\(hours)時間\(remainder)分", "\(hours) ч \(remainder) мин")
        }
        return snapshot.localized("\(minutes)分钟", "\(minutes) min", "\(minutes)분", "\(minutes)分", "\(minutes) мин")
    }
}

private extension Color {
    init?(hex: String) {
        let value = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard value.count == 6, let number = UInt64(value, radix: 16) else { return nil }
        self.init(red: Double((number >> 16) & 0xFF) / 255, green: Double((number >> 8) & 0xFF) / 255, blue: Double(number & 0xFF) / 255)
    }
}
