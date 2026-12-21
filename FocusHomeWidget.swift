import SwiftUI
import WidgetKit

private extension FocusHomeWidget {
    static let tint = Color(hex: "7C9BCE")
}

struct FocusHomeWidget: Widget {
    static let kind = "FocusClockHomeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: FocusHomeTimelineProvider()) { entry in
            FocusHomeWidgetView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("FocusClock")
        .description("查看当前专注状态与计时进度。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct FocusHomeEntry: TimelineEntry {
    let date: Date
    let snapshot: FocusWidgetSnapshot
}

private struct FocusHomeTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusHomeEntry {
        FocusHomeEntry(date: Date(), snapshot: .idle)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusHomeEntry) -> Void) {
        completion(FocusHomeEntry(date: Date(), snapshot: FocusWidgetSharedStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusHomeEntry>) -> Void) {
        let entry = FocusHomeEntry(date: Date(), snapshot: FocusWidgetSharedStore.load())
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(15 * 60))))
    }
}

private struct FocusHomeWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let snapshot: FocusWidgetSnapshot

    private var tint: Color { Color(hex: snapshot.colorHex) ?? Color(hex: "7C9BCE")! }
    private var isActive: Bool { snapshot.isRunning || snapshot.isPaused }
    private var status: String {
        if snapshot.isPaused { return "已暂停" }
        if snapshot.isRunning { return "专注中" }
        return "准备开始"
    }
    private var timerText: String {
        let seconds = max(0, snapshot.frozenSeconds)
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remainder = seconds % 60
        return hours > 0
            ? String(format: "%02d:%02d:%02d", hours, minutes, remainder)
            : String(format: "%02d:%02d", minutes, remainder)
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallLayout
            case .systemLarge:
                largeLayout
            default:
                mediumLayout
            }
        }
        .padding()
        .containerBackground(for: .widget) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.13), Color.clear, tint.opacity(0.035)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(tint.opacity(0.16), lineWidth: 0.8)
                }
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            Spacer(minLength: 0)
            Text(snapshot.title)
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .lineLimit(2)
                .foregroundStyle(.primary)
            timer
                .font(.system(size: 27, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.65)
                .lineLimit(1)
            statusLabel
            widgetControl
        }
    }

    private var mediumLayout: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                header
                Spacer(minLength: 0)
                Text(snapshot.title)
                    .font(.system(.headline, design: .rounded, weight: .semibold))
                    .lineLimit(2)
                statusLabel
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 10) {
                timer
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if snapshot.modeRaw == "countdown" {
                    progressRing
                        .frame(width: 48, height: 48)
                } else {
                    Image(systemName: snapshot.isPaused ? "pause.circle.fill" : "stopwatch")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(tint)
                }
                widgetControl
            }
        }
    }

    private var largeLayout: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                header
                Spacer()
                statusLabel
            }
            Spacer(minLength: 2)
            Text(snapshot.title)
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .lineLimit(2)
            HStack(alignment: .center, spacing: 18) {
                progressRing
                    .frame(width: 76, height: 76)
                VStack(alignment: .leading, spacing: 5) {
                    timer
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.65)
                        .lineLimit(1)
                    Text(snapshot.modeRaw == "stopwatch" ? "正计时" : "专注倒计时")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 2)
            HStack {
                Label("FocusClock", systemImage: "timer")
                Spacer()
                Text(isActive ? "保持自己的节奏" : "准备进入专注")
                widgetControl
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var widgetControl: some View {
        if snapshot.isRunning || snapshot.isPaused {
            Button(intent: ToggleFocusWidgetIntent()) {
                Label(snapshot.isPaused ? "继续" : "暂停", systemImage: snapshot.isPaused ? "play.fill" : "pause.fill")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(tint.opacity(0.14)))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        } else {
            Button(intent: StartFocusWidgetIntent()) {
                Label("开始", systemImage: "play.fill")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(tint.opacity(0.14)))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Circle().fill(tint).frame(width: 7, height: 7)
            Text("FOCUSCLOCK")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1.1)
                .foregroundStyle(.secondary)
        }
    }

    private var statusLabel: some View {
        Text(status)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(snapshot.isRunning ? tint : .secondary)
    }

    @ViewBuilder
    private var timer: some View {
        if snapshot.isRunning, snapshot.modeRaw == "countdown", let end = snapshot.endDate, end > Date() {
            Text(timerInterval: Date()...end, countsDown: true)
                .monospacedDigit()
                .foregroundStyle(.primary)
        } else if snapshot.isRunning, snapshot.modeRaw == "stopwatch", let start = snapshot.startDate {
            Text(start, style: .timer)
                .monospacedDigit()
                .foregroundStyle(.primary)
        } else {
            Text(timerText)
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
    }

    private var progressRing: some View {
        let progress: Double = {
            guard snapshot.totalSeconds > 0 else { return 0 }
            if snapshot.isRunning, snapshot.modeRaw == "countdown", let end = snapshot.endDate {
                let remaining = max(0, end.timeIntervalSinceNow)
                return min(1, max(0, 1 - remaining / Double(snapshot.totalSeconds)))
            }
            if snapshot.isPaused || !snapshot.isRunning {
                return min(1, max(0, 1 - Double(snapshot.frozenSeconds) / Double(snapshot.totalSeconds)))
            }
            return 0
        }()
        return ZStack {
            Circle().stroke(tint.opacity(0.16), lineWidth: 6)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(tint, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: snapshot.isPaused ? "pause.fill" : (snapshot.isRunning ? "leaf.fill" : "play.fill"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(tint)
        }
    }
}

private extension Color {
    init?(hex: String) {
        let value = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard value.count == 6, let number = UInt64(value, radix: 16) else { return nil }
        self.init(
            red: Double((number >> 16) & 0xFF) / 255,
            green: Double((number >> 8) & 0xFF) / 255,
            blue: Double(number & 0xFF) / 255
        )
    }
}
