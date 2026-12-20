import SwiftUI
import WidgetKit

#if canImport(ActivityKit)
import ActivityKit

/// 灵动岛与锁屏实时活动 Widget。
/// 请将此文件添加到你的 Widget Extension Target 中，并在 WidgetBundle 里注册 `FocusLiveActivityWidget()`。
/// 同时确保主 App 的 Info.plist 中已添加：
/// `NSSupportsLiveActivities` = `YES`
@available(iOS 16.2, *)
struct FocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            FocusLockScreenView(state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.65))
                .activitySystemActionForegroundColor(accentColor(for: context.state))
        } dynamicIsland: { context in
            let state = context.state
            let tint = accentColor(for: state)
            
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Image(systemName: statusIcon(for: state))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(tint)
                        Text(state.modeRaw == "countdown" ? "倒计时" : "正计时")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.leading, 8)
                    .padding(.top, 2)
                }
                
                DynamicIslandExpandedRegion(.trailing) {
                    FocusIslandTimerText(state: state, font: .system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(state.isPaused ? .white.opacity(0.7) : tint)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.trailing, 8)
                        .padding(.top, 2)
                }
                
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(state.title)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 6)
                            Text(statusText(for: state))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.white.opacity(0.72))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        if state.modeRaw == "countdown", state.totalSeconds > 0 {
                            FocusIslandProgressBar(state: state, tint: tint)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 6)
                }
            } compactLeading: {
                Image(systemName: statusIcon(for: state))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
            } compactTrailing: {
                FocusIslandTimerText(state: state, font: .system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(state.isPaused ? .white.opacity(0.7) : tint)
                    .fixedSize(horizontal: true, vertical: false)
            } minimal: {
                Image(systemName: statusIcon(for: state))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .keylineTint(tint)
        }
    }
    
    private func accentColor(for state: FocusActivityAttributes.ContentState) -> Color {
        Color(hex: state.colorHex) ?? .blue
    }
    
    private func statusIcon(for state: FocusActivityAttributes.ContentState) -> String {
        if state.isCompleted { return "checkmark.circle.fill" }
        if state.isPaused { return "pause.fill" }
        return state.modeRaw == "countdown" ? "timer" : "stopwatch"
    }
    
    private func statusText(for state: FocusActivityAttributes.ContentState) -> String {
        if state.isCompleted { return "已完成" }
        if state.isPaused { return "已暂停" }
        return state.modeRaw == "countdown" ? "倒计时专注中" : "正计时专注中"
    }
    
    private func formatShortMinutes(_ totalSeconds: Int) -> String {
        let mins = max(1, totalSeconds / 60)
        let h = mins / 60
        let m = mins % 60
        if h > 0 && m > 0 { return "\(h)h \(m)m" }
        if h > 0 { return "\(h)h" }
        return "\(m)m"
    }
}

// MARK: - Lock Screen / StandBy View

@available(iOS 16.2, *)
private struct FocusLockScreenView: View {
    let state: FocusActivityAttributes.ContentState
    
    private var tint: Color {
        Color(hex: state.colorHex) ?? .blue
    }
    
    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.22))
                        .frame(width: 38, height: 38)
                    Image(systemName: state.isCompleted ? "checkmark" : (state.isPaused ? "pause.fill" : (state.modeRaw == "countdown" ? "timer" : "stopwatch")))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(tint)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(state.isCompleted ? "专注完成" : (state.isPaused ? "已暂停" : (state.modeRaw == "countdown" ? "专注倒计时" : "专注正计时")))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.72))
                }
                
                Spacer()
                
                FocusIslandTimerText(state: state, font: .system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(state.isPaused ? .white.opacity(0.72) : .white)
            }
            
            if state.modeRaw == "countdown", state.totalSeconds > 0 {
                FocusIslandProgressBar(state: state, tint: tint)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

// MARK: - Native Live Timer Text & Progress Bar

@available(iOS 16.2, *)
private struct FocusIslandTimerText: View {
    let state: FocusActivityAttributes.ContentState
    let font: Font
    
    var body: some View {
        Group {
            if state.isCompleted {
                Text(formatClock(state.totalSeconds))
            } else if state.isPaused {
                Text(formatClock(state.frozenSeconds))
            } else if state.modeRaw == "countdown", let end = state.endDate, end > Date() {
                Text(timerInterval: Date()...end, countsDown: true)
            } else if state.modeRaw == "stopwatch", let start = state.startDate {
                Text(start, style: .timer)
            } else {
                Text(formatClock(state.frozenSeconds))
            }
        }
        .font(font)
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .contentTransition(.numericText(countsDown: state.modeRaw == "countdown"))
    }
    
    private func formatClock(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let h = clamped / 3600
        let m = (clamped % 3600) / 60
        let s = clamped % 60
        if h > 0 {
            return String(format: "%02d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }
}

@available(iOS 16.2, *)
private struct FocusIslandProgressBar: View {
    let state: FocusActivityAttributes.ContentState
    let tint: Color
    
    var body: some View {
        if state.isCompleted {
            ProgressView(value: 1.0)
                .tint(tint)
        } else if !state.isPaused, let end = state.endDate, end > Date() {
            let start = end.addingTimeInterval(-TimeInterval(max(1, state.totalSeconds)))
            ProgressView(timerInterval: start...end, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(tint)
        } else {
            let elapsed = max(0, state.totalSeconds - state.frozenSeconds)
            let ratio = state.totalSeconds > 0 ? min(1, Double(elapsed) / Double(state.totalSeconds)) : 0
            ProgressView(value: ratio)
                .tint(tint.opacity(0.65))
        }
    }
}

// MARK: - Local Hex Helper (Widget Extension Safe)

private extension Color {
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return nil }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
#endif
