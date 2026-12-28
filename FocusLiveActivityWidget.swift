import SwiftUI
import WidgetKit

#if canImport(ActivityKit)
import ActivityKit

@available(iOS 16.2, *)
struct FocusLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            FocusLockScreenView(state: context.state)
                // Keep the system activity container transparent; the view below
                // supplies the native Liquid Glass surface on iOS 26 and a
                // material fallback on earlier supported versions.
                .activityBackgroundTint(.clear)
                .activitySystemActionForegroundColor(focusReadableAccent(for: accentColor(for: context.state), colorScheme: .dark))
        } dynamicIsland: { context in
            let state = context.state
            let tint = accentColor(for: state)
            let compactSymbol = Image(systemName: statusIcon(for: state))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(focusReadableAccent(for: tint, colorScheme: .dark))
            let compactTimer = FocusIslandTimerText(state: state, font: .system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(state.isPaused ? .secondary : tint)
                .frame(width: 54, alignment: .trailing)
                .padding(.trailing, 2)

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Image(systemName: statusIcon(for: state))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(focusReadableAccent(for: tint, colorScheme: .dark))
                        Text(WidgetL10n.modeLabel(state.modeRaw, lang: state.langRaw))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }
                    .padding(.leading, 8)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    FocusIslandTimerText(state: state, font: .system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(state.isPaused ? .secondary : tint)
                        .frame(maxWidth: 104, alignment: .trailing)
                        .padding(.trailing, 8)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(alignment: .center, spacing: 8) {
                            Text(state.title)
                                .privacySensitive()
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(WidgetL10n.statusText(state))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        if state.modeRaw == "countdown", state.totalSeconds > 0 {
                            FocusIslandProgressBar(state: state, tint: tint)
                                .privacySensitive()
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 5)
                }
            } compactLeading: {
                if #available(iOS 27.0, *) {
                    FocusIslandWidthAdaptation(regular: compactSymbol.padding(.leading, 2), limited: compactSymbol)
                } else {
                    compactSymbol.padding(.leading, 2)
                }
            } compactTrailing: {
                if #available(iOS 27.0, *) {
                    // iPhone 18 Pro can show two compact activities side by side.
                    // Let the system remove the trailing region when it has less room.
                    FocusIslandWidthAdaptation(regular: compactTimer, limited: EmptyView())
                } else {
                    compactTimer
                }
            } minimal: {
                compactSymbol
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
}

@available(iOS 27.0, *)
private struct FocusIslandWidthAdaptation<Regular: View, Limited: View>: View {
    @Environment(\.isDynamicIslandLimitedInWidth) private var limitedWidth
    let regular: Regular
    let limited: Limited

    var body: some View {
        if limitedWidth {
            limited
        } else {
            regular
        }
    }
}

@available(iOS 16.2, *)
private enum WidgetL10n {
    static func t(lang: String, zh: String, en: String, ko: String, ja: String, ru: String) -> String {
        switch lang {
        case "en": return en
        case "ko": return ko
        case "ja": return ja
        case "ru": return ru
        default: return zh
        }
    }

    static func modeLabel(_ modeRaw: String, lang: String) -> String {
        if modeRaw == "countdown" {
            return t(lang: lang, zh: "倒计时", en: "Timer", ko: "타이머", ja: "タイマー", ru: "Таймер")
        }
        return t(lang: lang, zh: "正计时", en: "Stopwatch", ko: "스톱워치", ja: "ストップ", ru: "Секундомер")
    }

    static func statusText(_ state: FocusActivityAttributes.ContentState) -> String {
        let lang = state.langRaw
        if state.isCompleted {
            return t(lang: lang, zh: "已完成", en: "Done", ko: "완료", ja: "完了", ru: "Готово")
        }
        if state.isPaused {
            return t(lang: lang, zh: "已暂停", en: "Paused", ko: "일시정지", ja: "一時停止", ru: "Пауза")
        }
        if state.modeRaw == "countdown" {
            return t(lang: lang, zh: "专注中", en: "Focusing", ko: "집중 중", ja: "集中中", ru: "В фокусе")
        }
        return t(lang: lang, zh: "正计时中", en: "Running", ko: "진행 중", ja: "計測中", ru: "Идёт")
    }

    static func lockSubtitle(_ state: FocusActivityAttributes.ContentState) -> String {
        let lang = state.langRaw
        if state.isCompleted {
            return t(lang: lang, zh: "专注完成", en: "Session Complete", ko: "집중 완료", ja: "集中完了", ru: "Завершено")
        }
        if state.isPaused {
            return t(lang: lang, zh: "已暂停", en: "Paused", ko: "일시정지", ja: "一時停止", ru: "Пауза")
        }
        if state.modeRaw == "countdown" {
            return t(lang: lang, zh: "专注倒计时", en: "Focus Countdown", ko: "집중 카운트다운", ja: "集中カウントダウン", ru: "Обратный отсчёт")
        }
        return t(lang: lang, zh: "专注正计时", en: "Focus Stopwatch", ko: "집중 스톱워치", ja: "集中ストップウォッチ", ru: "Секундомер")
    }
}

@available(iOS 16.2, *)
private struct FocusLockScreenView: View {
    @Environment(\.colorScheme) private var colorScheme
    let state: FocusActivityAttributes.ContentState
    private var tint: Color { Color(hex: state.colorHex) ?? .blue }

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            // Header: identity and current state.
            HStack(spacing: 9) {
                Image(systemName: state.isCompleted ? "checkmark.circle.fill" : (state.isPaused ? "pause.fill" : (state.modeRaw == "countdown" ? "timer" : "stopwatch")))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(focusReadableAccent(for: tint, colorScheme: colorScheme))
                    .frame(width: 30, height: 30)
                    .background(tint.opacity(0.14), in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(state.title)
                                .privacySensitive()
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(WidgetL10n.lockSubtitle(state))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Text(WidgetL10n.statusText(state))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(focusReadableAccent(for: tint, colorScheme: colorScheme))
                    .lineLimit(1)
            }

            // The timer is the primary element and gets its own full-width row.
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                FocusIslandTimerText(
                    state: state,
                    font: .system(size: 39, weight: .bold, design: .rounded)
                )
                .foregroundStyle(state.isPaused ? .secondary : .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if state.modeRaw == "countdown", state.totalSeconds > 0 {
                FocusIslandProgressBar(state: state, tint: tint)
                                .privacySensitive()
                    .frame(height: 5)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 17)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Keep the activity surface transparent so iOS 26 Glass and the
        // system appearance can render the Lock Screen card without a black fill.
        .background {
            let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
            if #available(iOS 26.0, *) {
                shape.fill(Color.clear)
                    .glassEffect(.regular.tint(tint.opacity(0.12)), in: shape)
                    .overlay {
                        shape.strokeBorder(
                            Color.white.opacity(colorScheme == .dark ? 0.20 : 0.44),
                            lineWidth: 0.7
                        )
                    }
            } else {
                shape.fill(.ultraThinMaterial)
                    .overlay {
                        shape.fill(LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.16 : 0.42),
                                Color.white.opacity(0.025),
                                Color.black.opacity(colorScheme == .dark ? 0.12 : 0.035)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                    }
                    .overlay {
                        shape.strokeBorder(
                            Color.white.opacity(colorScheme == .dark ? 0.20 : 0.48),
                            lineWidth: 0.8
                        )
                    }
            }
        }
    }
}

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
            } else if state.modeRaw == "countdown", let end = state.endDate {
                if let interval = FocusCountdownDisplayClock.interval(until: end) {
                    Text(timerInterval: interval, countsDown: true)
                } else {
                    Text("00:00")
                }
            } else if state.modeRaw == "stopwatch", let start = state.startDate {
                Text(start, style: .timer)
            } else {
                Text(formatClock(state.frozenSeconds))
            }
        }
        .privacySensitive()
        .font(font)
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func formatClock(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let h = clamped / 3600
        let m = (clamped % 3600) / 60
        let s = clamped % 60
        return h > 0 ? String(format: "%02d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}

@available(iOS 16.2, *)
private struct FocusIslandProgressBar: View {
    let state: FocusActivityAttributes.ContentState
    let tint: Color

    var body: some View {
        if state.isCompleted {
            ProgressView(value: 1.0).tint(tint)
        } else if !state.isPaused, let end = state.endDate {
            if end > Date() {
                let start = end.addingTimeInterval(-TimeInterval(max(1, state.totalSeconds)))
                ProgressView(timerInterval: start...end, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                    .tint(tint)
            } else {
                ProgressView(value: 1.0).tint(tint)
            }
        } else {
            let elapsed = max(0, state.totalSeconds - state.frozenSeconds)
            let ratio = state.totalSeconds > 0 ? min(1, Double(elapsed) / Double(state.totalSeconds)) : 0
            ProgressView(value: ratio).tint(tint.opacity(0.65))
        }
    }
}

private extension Color {
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return nil }
        self.init(red: Double((value >> 16) & 0xFF) / 255.0, green: Double((value >> 8) & 0xFF) / 255.0, blue: Double(value & 0xFF) / 255.0)
    }
}
#endif
