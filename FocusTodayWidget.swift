import SwiftUI
import WidgetKit

struct FocusTodayWidget: Widget {
    static let kind = "FocusClockTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: FocusTodayTimelineProvider()) { entry in
            FocusTodayWidgetView(snapshot: entry.snapshot, date: entry.date)
        }
        .configurationDisplayName("今日专注时长")
        .description("查看今天累计的专注时间，包含当前正在进行的专注。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct FocusTodayEntry: TimelineEntry {
    let date: Date
    let snapshot: FocusWidgetSnapshot
}

private struct FocusTodayTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusTodayEntry {
        FocusTodayEntry(date: Date(), snapshot: .idle)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusTodayEntry) -> Void) {
        completion(FocusTodayEntry(date: Date(), snapshot: FocusWidgetSharedStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusTodayEntry>) -> Void) {
        let now = Date()
        let entry = FocusTodayEntry(date: now, snapshot: FocusWidgetSharedStore.load())
        completion(Timeline(entries: [entry], policy: .after(Calendar.current.date(byAdding: .minute, value: 1, to: now) ?? now.addingTimeInterval(60))))
    }
}

private struct FocusTodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let snapshot: FocusWidgetSnapshot
    let date: Date

    private var tint: Color { Color(hex: snapshot.colorHex) ?? .blue }
    private var totalSeconds: Int {
        let completed = max(0, snapshot.todayFocusSeconds ?? 0)
        guard (snapshot.isFocusSession ?? true), snapshot.isRunning || snapshot.isPaused else { return completed }
        let active: Int
        if snapshot.modeRaw == "countdown" {
            if snapshot.isPaused {
                active = min(max(0, snapshot.totalSeconds), max(0, snapshot.totalSeconds - snapshot.frozenSeconds))
            } else if let end = snapshot.endDate {
                active = min(max(0, snapshot.totalSeconds), max(0, snapshot.totalSeconds - Int(ceil(end.timeIntervalSince(date)))))
            } else {
                active = 0
            }
        } else if snapshot.isPaused {
            active = max(0, snapshot.frozenSeconds)
        } else if let start = snapshot.startDate {
            active = max(0, Int(date.timeIntervalSince(start)))
        } else {
            active = 0
        }
        return completed + active
    }

    var body: some View {
        Group {
            if family == .systemMedium {
                HStack(alignment: .center, spacing: 14) {
                    valueBlock
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 5) {
                        Text("今天")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Image(systemName: "clock")
                            .font(.system(size: 23, weight: .regular))
                            .foregroundStyle(tint)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("今日专注")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    valueBlock
                    Spacer(minLength: 0)
                    Text(snapshot.isRunning && (snapshot.isFocusSession ?? true) ? "正在累计" : "累计时长")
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

    private var valueBlock: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(formatDuration(totalSeconds))
                .font(.system(size: family == .systemSmall ? 29 : 36, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.62)
                .lineLimit(1)
                .monospacedDigit()
                .foregroundStyle(.primary)
            if family == .systemMedium {
                Text("今日专注时长")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let minutes = max(0, seconds) / 60
        let hours = minutes / 60
        let remainder = minutes % 60
        if hours > 0 { return "\(hours)小时\(remainder)分" }
        return "\(minutes)分钟"
    }
}

private extension Color {
    init?(hex: String) {
        let value = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard value.count == 6, let number = UInt64(value, radix: 16) else { return nil }
        self.init(red: Double((number >> 16) & 0xFF) / 255, green: Double((number >> 8) & 0xFF) / 255, blue: Double(number & 0xFF) / 255)
    }
}
