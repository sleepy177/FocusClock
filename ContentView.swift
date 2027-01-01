import SwiftUI
import Combine
import PhotosUI
import WidgetKit
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#endif
#if canImport(ImageIO)
import ImageIO
#endif
#if canImport(QuartzCore)
import QuartzCore
#endif
#if canImport(AudioToolbox)
import AudioToolbox
#endif
#if canImport(ActivityKit)
import ActivityKit
#endif
#if canImport(HealthKit)
import HealthKit
#endif

// MARK: - Compatibility Layer

#if canImport(UIKit)
@MainActor
private enum HapticCompat {
    static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func selection() { UISelectionFeedbackGenerator().selectionChanged() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
#else
@MainActor
private enum HapticCompat {
    static func light() {}
    static func medium() {}
    static func selection() {}
    static func success() {}
    static func warning() {}
}
#endif

extension Animation {
    static func compatSnappy(duration: Double = 0.22) -> Animation {
        .spring(response: duration, dampingFraction: 0.82)
    }
}

extension View {
    @ViewBuilder
    func compatHapticSelection<T: Equatable>(_ trigger: T) -> some View {
        self.onChange(of: trigger) { _, _ in HapticCompat.selection() }
    }
    @ViewBuilder
    func compatHapticSuccess<T: Equatable>(_ trigger: T) -> some View {
        self.onChange(of: trigger) { _, _ in HapticCompat.success() }
    }
    @ViewBuilder
    func compatHapticWarning<T: Equatable>(_ trigger: T) -> some View {
        self.onChange(of: trigger) { _, _ in HapticCompat.warning() }
    }
    @ViewBuilder
    func compatHapticLight<T: Equatable>(_ trigger: T) -> some View {
        self.onChange(of: trigger) { _, _ in HapticCompat.light() }
    }
    @ViewBuilder
    func compatHapticMedium<T: Equatable>(_ trigger: T) -> some View {
        self.onChange(of: trigger) { _, _ in HapticCompat.medium() }
    }
}

// MARK: - Constants

private enum AppRadius {
    static let card: CGFloat = 24
    static let listRow: CGFloat = 20
    static let inner: CGFloat = 12
}

private enum UISounds {
    private static var lastGearTickTime: CFTimeInterval = 0
    static func presetTap() {
#if canImport(AudioToolbox)
        AudioServicesPlaySystemSound(1104)
#endif
    }
    static func wheelGearTick() {
#if canImport(QuartzCore) && canImport(AudioToolbox)
        let now = CACurrentMediaTime()
        guard now - lastGearTickTime >= 0.045 else { return }
        lastGearTickTime = now
        AudioServicesPlaySystemSound(1157)
#endif
    }
    static func playCompletion(id: Int) {
#if canImport(AudioToolbox)
        AudioServicesPlaySystemSound(SystemSoundID(id))
#endif
    }
}

struct CompletionSoundOption: Identifiable {
    let id: Int
    let key: String
    static let all: [CompletionSoundOption] = [
        CompletionSoundOption(id: 1007, key: "crisp"),
        CompletionSoundOption(id: 1057, key: "drop"),
        CompletionSoundOption(id: 1013, key: "bell"),
        CompletionSoundOption(id: 1003, key: "soft")
    ]
}

// MARK: - Language & L10n

enum AppLanguage: String, CaseIterable, Identifiable {
    case zhHans = "zh-Hans", en, ko, ja, ru
    var id: String { rawValue }
    var nativeName: String {
        switch self {
        case .zhHans: return "中文"
        case .en: return "English"
        case .ko: return "한국어"
        case .ja: return "日本語"
        case .ru: return "Русский"
        }
    }
    var localeIdentifier: String {
        switch self {
        case .zhHans: return "zh_Hans"
        case .en: return "en_US"
        case .ko: return "ko_KR"
        case .ja: return "ja_JP"
        case .ru: return "ru_RU"
        }
    }
}

struct L10n {
    let lang: AppLanguage
    private func t(zh: String, en: String, ko: String, ja: String, ru: String) -> String {
        switch lang {
        case .zhHans: return zh
        case .en: return en
        case .ko: return ko
        case .ja: return ja
        case .ru: return ru
        }
    }
    var appTitle: String { t(zh: "知序", en: "Focus Clock", ko: "집중 시계", ja: "集中タイマー", ru: "Фокус") }
    func tabTitle(_ tab: DockTab) -> String {
        switch tab {
        case .timer: return t(zh: "专注", en: "Focus", ko: "집중", ja: "集中", ru: "Фокус")
        case .readiness: return t(zh: "状态", en: "Readiness", ko: "상태", ja: "状態", ru: "Состояние")
        case .tasks: return t(zh: "任务", en: "Tasks", ko: "작업", ja: "タスク", ru: "Задачи")
        case .timeline: return t(zh: "洞察", en: "Insights", ko: "인사이트", ja: "インサイト", ru: "Аналитика")
        case .settings: return t(zh: "设置", en: "Settings", ko: "설정", ja: "設定", ru: "Настройки")
        }
    }
    func appearanceLabel(_ a: GlassAppearance) -> String {
        switch a {
        case .liquidGlass: return t(zh: "液态玻璃", en: "Liquid Glass", ko: "리퀴드 글래스", ja: "リキッドガラス", ru: "Стекло")
        case .frosted: return t(zh: "磨砂", en: "Frosted", ko: "프로스트", ja: "すりガラス", ru: "Матовый")
        }
    }
    func modeLabel(_ mode: ClockMode) -> String {
        switch mode {
        case .countdown: return t(zh: "倒计时", en: "Countdown", ko: "카운트다운", ja: "カウントダウン", ru: "Обратный")
        case .stopwatch: return t(zh: "正计时", en: "Stopwatch", ko: "스톱워치", ja: "ストップウォッチ", ru: "Секундомер")
        }
    }
    var focus: String { t(zh: "专注", en: "Focus", ko: "집중", ja: "集中", ru: "Фокус") }
    var rest: String { t(zh: "休息", en: "Break", ko: "휴식", ja: "休憩", ru: "Перерыв") }
    var resting: String { t(zh: "休息中", en: "On break", ko: "휴식 중", ja: "休憩中", ru: "Перерыв") }
    var readyFocus: String { t(zh: "准备专注", en: "Ready to focus", ko: "집중 준비", ja: "集中の準備", ru: "Готов к фокусу") }
    var firstSessionPromptTitle: String { t(zh: "先设定专注时长", en: "Set your focus time", ko: "집중 시간을 먼저 설정하세요", ja: "集中時間を設定", ru: "Сначала задайте время фокуса") }
    var firstSessionPromptHint: String { t(zh: "点击时间盘，选择本次专注时长", en: "Tap the dial to choose a session length", ko: "다이얼을 눌러 집중 시간을 선택하세요", ja: "ダイヤルをタップして時間を選択", ru: "Нажмите на циферблат, чтобы выбрать длительность") }
    var firstSessionActionTitle: String { t(zh: "设定时长", en: "Set Duration", ko: "시간 설정", ja: "時間を設定", ru: "Задать время") }
    var focusing: String { t(zh: "专注中", en: "Focusing", ko: "집중 중", ja: "集中中", ru: "В фокусе") }
    var paused: String { t(zh: "已暂停", en: "Paused", ko: "일시정지", ja: "一時停止", ru: "Пауза") }
    func readyCustom(_ name: String) -> String { t(zh: "准备\(name)", en: "Ready: \(name)", ko: "\(name) 준비", ja: "\(name)の準備", ru: "Готов: \(name)") }
    var startFocus: String { t(zh: "开始专注", en: "Start Focus", ko: "집중 시작", ja: "集中開始", ru: "Начать фокус") }
    var startBreak: String { t(zh: "开始休息", en: "Start Break", ko: "휴식 시작", ja: "休憩開始", ru: "Начать отдых") }
    var startStopwatch: String { t(zh: "开始正计时", en: "Start Stopwatch", ko: "스톱워치 시작", ja: "開始", ru: "Старт") }
    var pause: String { t(zh: "暂停", en: "Pause", ko: "일시정지", ja: "一時停止", ru: "Пауза") }
    var resume: String { t(zh: "继续", en: "Resume", ko: "계속", ja: "再開", ru: "Продолжить") }
    var end: String { t(zh: "结束", en: "End", ko: "종료", ja: "終了", ru: "Завершить") }
    var confirmEnd: String { t(zh: "确认结束", en: "Confirm", ko: "종료 확인", ja: "終了を確認", ru: "Точно?") }
    var recordStorageWarning: String { t(zh: "知序数据暂时无法保存", en: "Zhixu data temporarily unavailable", ko: "집중 데이터를 일시적으로 저장할 수 없습니다", ja: "集中データを一時的に保存できません", ru: "Данные фокуса временно недоступны") }
    var recordStorageMessage: String { t(zh: "原有任务与记录不会被覆盖。开始、暂停或继续只有保存成功后才生效；存储恢复后可再次操作。若本次结束还未保存，请先保留应用并重试。", en: "Existing tasks and records will not be overwritten. Start, pause or resume takes effect only after saving succeeds; retry when storage is available. If this session's end is not yet saved, keep the app open and retry.", ko: "기존 기록은 덮어쓰지 않습니다. 시작, 일시 정지 또는 재개는 저장이 성공한 뒤에만 반영됩니다. 저장소가 복구되면 다시 시도하세요. 종료 기록을 저장하지 못했다면 앱을 열어 둔 채 재시도하세요.", ja: "既存の記録は上書きされません。開始・一時停止・再開は保存に成功してから反映されます。保存領域が回復したら再試行してください。終了記録が未保存の場合はアプリを開いたまま再試行してください。", ru: "Существующие записи не будут перезаписаны. Запуск, пауза и возобновление вступают в силу только после сохранения. Повторите попытку, когда хранилище станет доступно. Если завершение сеанса ещё не сохранено, оставьте приложение открытым и повторите попытку.") }
    var recordRemovalBlockedTitle: String { t(zh: "未能确认删除记录", en: "Record deletion not confirmed", ko: "기록 삭제를 확인하지 못했습니다", ja: "記録の削除を確認できません", ru: "Удаление записи не подтверждено") }
    var recordRemovalBlockedMessage: String { t(
        zh: "旧计时的结束或记录保存还未得到确认。为避免删除的记录重新出现，知序保留了这条记录。请先重试同步，再次选择删除。",
        en: "The earlier timer's end or the record write could not be verified. To prevent a deleted record from returning, Zhixu kept this record. Retry synchronization, then choose Delete again.",
        ko: "이전 타이머 종료 또는 기록 저장을 확인하지 못했습니다. 삭제된 기록이 다시 나타나지 않도록 이 기록을 유지했습니다. 동기화를 재시도한 뒤 삭제를 다시 선택하세요.",
        ja: "以前のタイマーの終了または記録の保存を確認できませんでした。削除した記録が復活しないように、この記録を保持しました。同期を再試行してから、もう一度削除を選んでください。",
        ru: "Не удалось подтвердить завершение прежнего таймера или сохранение записи. Чтобы удалённая запись не появилась снова, Zhixu сохранил её. Повторите синхронизацию, затем снова выберите удаление."
    ) }
    var recordStorageRetry: String { t(zh: "重试", en: "Retry", ko: "다시 시도", ja: "再試行", ru: "Повторить") }
    var adjustDuration: String { t(zh: "调节倒计时时长", en: "Adjust Duration", ko: "시간 조절", ja: "時間を調整", ru: "Длительность") }
    var done: String { t(zh: "完成", en: "Done", ko: "완료", ja: "完了", ru: "Готово") }
    var hourUnitShort: String { t(zh: "时", en: "h", ko: "시", ja: "時", ru: "ч") }
    var minuteUnitShort: String { t(zh: "分", en: "m", ko: "분", ja: "分", ru: "м") }
    var timerModeTitle: String { t(zh: "计时模式", en: "Timer mode", ko: "타이머 모드", ja: "タイマーモード", ru: "Режим таймера") }
    var timerHoursLabel: String { t(zh: "小时", en: "Hours", ko: "시간", ja: "時間", ru: "Часы") }
    var timerMinutesLabel: String { t(zh: "分钟", en: "Minutes", ko: "분", ja: "分", ru: "Минуты") }
    func appBuildVersion(_ version: String, _ build: String) -> String {
        t(zh: "版本 \(version) · 构建 \(build)", en: "Version \(version) · Build \(build)",
          ko: "버전 \(version) · 빌드 \(build)", ja: "バージョン \(version) · ビルド \(build)", ru: "Версия \(version) · Сборка \(build)")
    }
    /// Never show an untrusted remote error body as app-owned UI. Keep the
    /// real status code and translate only the app's known failure categories.
    func moriOnlineError(_ error: MoriAIServiceError) -> String {
        switch error {
        case .invalidEndpoint:
            return t(zh: "Mori 服务地址无效。请在设置中检查 HTTPS 地址。",
                     en: "The Mori service address is invalid. Check its HTTPS address in Settings.",
                     ko: "Mori 서비스 주소가 잘못되었습니다. 설정에서 HTTPS 주소를 확인하세요.",
                     ja: "Mori のサービスアドレスが無効です。設定で HTTPS アドレスを確認してください。",
                     ru: "Некорректный адрес сервиса Mori. Проверьте адрес HTTPS в настройках.")
        case .invalidResponse:
            return t(zh: "Mori 收到了无法识别的回复。请稍后重试。",
                     en: "Mori received an unrecognized response. Please try again later.",
                     ko: "Mori가 알 수 없는 응답을 받았습니다. 잠시 후 다시 시도하세요.",
                     ja: "Mori は認識できない応答を受信しました。しばらくしてから再試行してください。",
                     ru: "Mori получил непонятный ответ. Повторите попытку позже.")
        case .redirected:
            return t(zh: "服务地址已重定向。为保护隐私，消息未转发；请检查设置。",
                     en: "The service redirected the request. To protect your privacy, it was not forwarded. Check Settings.",
                     ko: "서비스 주소가 변경되었습니다. 개인정보 보호를 위해 요청을 전달하지 않았습니다. 설정을 확인하세요.",
                     ja: "サービスがリダイレクトを返しました。プライバシー保護のため転送していません。設定を確認してください。",
                     ru: "Сервис вернул перенаправление. Для защиты приватности запрос не был перенаправлен. Проверьте настройки.")
        case .httpStatus(let status):
            switch status {
            case 401, 403:
                return t(zh: "服务拒绝了请求（HTTP \(status)）。请检查服务访问权限。",
                         en: "The service denied the request (HTTP \(status)). Check service access.",
                         ko: "서비스에서 요청을 거부했습니다(HTTP \(status)). 접근 권한을 확인하세요.",
                         ja: "サービスがリクエストを拒否しました（HTTP \(status)）。アクセス権限を確認してください。",
                         ru: "Сервис отклонил запрос (HTTP \(status)). Проверьте права доступа.")
            case 413:
                return t(zh: "服务拒绝了过大的请求（HTTP 413）。请缩短消息后重试。",
                         en: "The service rejected a request that was too large (HTTP 413). Try a shorter message.",
                         ko: "요청이 너무 커서 서비스가 거부했습니다(HTTP 413). 메시지를 줄여 다시 시도하세요.",
                         ja: "リクエストが大きすぎるため拒否されました（HTTP 413）。メッセージを短くして再試行してください。",
                         ru: "Сервис отклонил слишком большой запрос (HTTP 413). Попробуйте более короткое сообщение.")
            case 429:
                return t(zh: "服务限制了请求频率（HTTP 429）。请稍后重试。",
                         en: "The service is limiting requests (HTTP 429). Try again later.",
                         ko: "서비스의 요청 빈도가 제한되었습니다(HTTP 429). 잠시 후 다시 시도하세요.",
                         ja: "サービスがリクエスト頻度を制限しています（HTTP 429）。しばらくして再試行してください。",
                         ru: "Сервис ограничил частоту запросов (HTTP 429). Повторите попытку позже.")
            default:
                return t(zh: "Mori 服务请求失败（HTTP \(status)）。请稍后重试，或检查服务配置。",
                         en: "The Mori service request failed (HTTP \(status)). Try again later or check its configuration.",
                         ko: "Mori 서비스 요청에 실패했습니다(HTTP \(status)). 잠시 후 다시 시도하거나 서비스 설정을 확인하세요.",
                         ja: "Mori のリクエストに失敗しました（HTTP \(status)）。しばらくしてから再試行するか、サービス設定を確認してください。",
                         ru: "Запрос к сервису Mori не удался (HTTP \(status)). Повторите попытку позже или проверьте настройки сервиса.")
            }
        case .messageTooLong:
            return t(zh: "单条消息过长，请缩短后重试。", en: "The message is too long. Shorten it and try again.",
                     ko: "메시지가 너무 깁니다. 줄여서 다시 시도하세요.", ja: "メッセージが長すぎます。短くして再試行してください。",
                     ru: "Сообщение слишком длинное. Сократите его и повторите попытку.")
        case .emptyReply:
            return t(zh: "Mori 暂时没有生成回复，请再试一次。", en: "Mori did not receive a reply. Please try again.",
                     ko: "Mori가 답변을 받지 못했습니다. 다시 시도하세요.", ja: "Mori は応答を受信できませんでした。もう一度お試しください。",
                     ru: "Mori не получил ответ. Повторите попытку.")
        case .responseTooLarge:
            return t(zh: "Mori 收到的回复过大，请尝试缩短问题后重试。",
                     en: "The reply was too large. Try a shorter question.",
                     ko: "답변이 너무 큽니다. 질문을 줄여 다시 시도하세요.",
                     ja: "応答が大きすぎます。質問を短くして再試行してください。",
                     ru: "Ответ оказался слишком большим. Попробуйте более короткий вопрос.")
        case .timeout:
            return t(zh: "Mori 这次思考超时了，网络或模型服务响应较慢。请重试。",
                     en: "Mori's request timed out. The network or service may be slow. Please retry.",
                     ko: "Mori 요청 시간이 초과되었습니다. 네트워크나 서비스가 느릴 수 있습니다. 다시 시도하세요.",
                     ja: "Mori のリクエストがタイムアウトしました。ネットワークやサービスが遅い可能性があります。再試行してください。",
                     ru: "Истекло время ожидания Mori. Возможно, сеть или сервис работают медленно. Повторите попытку.")
        case .network:
            return t(zh: "暂时无法连接 Mori 服务，请检查网络后重试。",
                     en: "Could not connect to the Mori service. Check your network and retry.",
                     ko: "Mori 서비스에 연결할 수 없습니다. 네트워크를 확인하고 다시 시도하세요.",
                     ja: "Mori のサービスに接続できませんでした。ネットワークを確認して再試行してください。",
                     ru: "Не удалось подключиться к сервису Mori. Проверьте сеть и повторите попытку.")
        }
    }
    var moriLocalReplyUnavailable: String {
        t(zh: "设备端建议暂不可用。请重试；若仍失败，请检查是否安装了完整版本。本次不会自动转发到联网服务。",
          en: "On-device suggestions are temporarily unavailable. Try again; if it persists, check that you installed the full app. This request will not be sent online automatically.",
          ko: "기기 내 제안을 일시적으로 사용할 수 없습니다. 다시 시도하고 문제가 계속되면 전체 앱이 설치되었는지 확인하세요. 이 요청은 자동으로 온라인 전송되지 않습니다.",
          ja: "デバイス上の提案を一時的に利用できません。再試行し、続く場合は完全なアプリがインストールされているか確認してください。このリクエストが自動でオンライン送信されることはありません。",
          ru: "Локальные рекомендации временно недоступны. Повторите попытку; если проблема сохранится, убедитесь, что установлена полная версия приложения. Этот запрос не будет автоматически отправлен в сеть.")
    }
    func backgroundPhotoLabel(_ index: Int) -> String {
        t(zh: "背景照片 \(index)", en: "Background photo \(index)", ko: "배경 사진 \(index)",
          ja: "背景写真 \(index)", ru: "Фоновое фото \(index)")
    }
    func formatMinutes(_ minutes: Int) -> String {
        let clamped = max(1, minutes)
        let h = clamped / 60, m = clamped % 60
        if h > 0 && m > 0 { return t(zh: "\(h)小时\(m)分", en: "\(h)h \(m)m", ko: "\(h)시간 \(m)분", ja: "\(h)時間\(m)分", ru: "\(h) ч \(m) мин") }
        if h > 0 { return t(zh: "\(h)小时", en: "\(h) hr", ko: "\(h)시간", ja: "\(h)時間", ru: "\(h) ч") }
        return t(zh: "\(m)分钟", en: "\(m) min", ko: "\(m)분", ja: "\(m)分", ru: "\(m) мин")
    }
    func formatShortDuration(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        if clamped < 60 { return t(zh: "\(clamped)秒", en: "\(clamped)s", ko: "\(clamped)초", ja: "\(clamped)秒", ru: "\(clamped) с") }
        let h = clamped / 3600, m = (clamped % 3600) / 60
        if h > 0 && m > 0 { return t(zh: "\(h)小时\(m)分", en: "\(h)h \(m)m", ko: "\(h)시간 \(m)분", ja: "\(h)時間\(m)分", ru: "\(h) ч \(m) мин") }
        if h > 0 { return t(zh: "\(h)小时", en: "\(h)h", ko: "\(h)시간", ja: "\(h)時間", ru: "\(h) ч") }
        return t(zh: "\(m)分", en: "\(m)m", ko: "\(m)분", ja: "\(m)分", ru: "\(m) мин")
    }
    func formatExactDuration(_ totalSeconds: Int) -> String {
        let seconds = max(0, totalSeconds)
        let whole = seconds / 60 * 60
        let tail = seconds % 60
        if whole == 0 || tail == 0 { return formatShortDuration(seconds) }
        return formatShortDuration(whole) + " " + formatShortDuration(tail)
    }
    func completionHourRange(_ hour: Int) -> String {
        let range = String(format: "%02d:00–%02d:00", hour, hour + 2)
        return range + t(zh: " 完成", en: " completed", ko: " 완료", ja: " 完了", ru: " завершено")
    }
    var previousPeriod: String { t(zh: "上一时段", en: "Previous period", ko: "이전 기간", ja: "前の期間", ru: "Предыдущий период") }
    var nextPeriod: String { t(zh: "下一时段", en: "Next period", ko: "다음 기간", ja: "次の期間", ru: "Следующий период") }
    var cancel: String { t(zh: "取消", en: "Cancel", ko: "취소", ja: "キャンセル", ru: "Отмена") }
    var save: String { t(zh: "保存", en: "Save", ko: "저장", ja: "保存", ru: "Сохранить") }
    var saved: String { t(zh: "已保存", en: "Saved", ko: "저장됨", ja: "保存済み", ru: "Сохранено") }
    var clear: String { t(zh: "清空", en: "Clear", ko: "지우기", ja: "クリア", ru: "Очистить") }
    var delete: String { t(zh: "删除", en: "Delete", ko: "삭제", ja: "削除", ru: "Удалить") }
    var swipeClear: String { t(zh: "删除", en: "Delete", ko: "삭제", ja: "削除", ru: "Удалить") }
    var taskEditAction: String { t(zh: "编辑", en: "Edit", ko: "편집", ja: "編集", ru: "Изменить") }
    var swipeOtherActions: String { t(zh: "更多任务操作", en: "More task actions", ko: "추가 작업 메뉴", ja: "タスクの他の操作", ru: "Другие действия с задачей") }
    var taskReopenAction: String { t(zh: "恢复", en: "Reopen", ko: "다시 열기", ja: "再開", ru: "Возобновить") }
    var confirmDelete: String { t(zh: "确认删除", en: "Confirm", ko: "삭제 확인", ja: "削除確認", ru: "Удалить?") }
    var emptyToday: String { t(zh: "今天还没有完成的专注记录", en: "No completed sessions today", ko: "오늘 완료된 집중 기록이 없습니다", ja: "今日の完了記録はまだありません", ru: "Сегодня ещё нет записей") }
    var chartDurationValue: String { t(zh: "时长", en: "Duration", ko: "시간", ja: "時間", ru: "Время") }
    var chartNameLabel: String { t(zh: "名称", en: "Name", ko: "이름", ja: "名前", ru: "Название") }
    var chartTapHint: String { t(zh: "点击切换时长 / 名称", en: "Tap to toggle duration / name", ko: "탭하여 시간 / 이름 전환", ja: "タップで時間 / 名前を切替", ru: "Нажмите для смены") }
    func chartSessionCount(_ count: Int) -> String { t(zh: "共 \(count) 轮", en: "\(count) sessions", ko: "총 \(count)회", ja: "計\(count)回", ru: "Сессий: \(count)") }
    var swipeHint: String { t(zh: "左滑可删除", en: "Swipe left to delete", ko: "왼쪽으로 밀어 삭제", ja: "左スワイプで削除", ru: "Свайп влево для удаления") }
    var healthPermissionIntroTitle: String { t(zh: "连接 Apple 健康？", en: "Connect Apple Health?", ko: "Apple 건강에 연결할까요?", ja: "Apple ヘルスに接続しますか？", ru: "Подключить Apple Health?") }
    var healthPermissionIntroContinue: String { t(zh: "继续并请求授权", en: "Continue to permission", ko: "계속하고 권한 요청", ja: "続行して許可を求める", ru: "Продолжить и запросить доступ") }
    var healthPermissionIntroLater: String { t(zh: "暂不", en: "Not now", ko: "나중에", ja: "今はしない", ru: "Не сейчас") }
    var healthPermissionIntroMessage: String {
        t(
            zh: "知序希望读取 Apple 健康中的睡眠、静息心率、心率变异性（HRV）和活动能量，并读取最近 7 个完整日及前 7 个完整夜晚（跨午夜）以建立个人基线。授权后，应用启动或从后台返回前台时会读取这些项目；你也可在Mori健康卡片中手动重新读取。本次健康读取及其推断只在本机内存用于状态趋势与休息建议，不再写入新的专注记录或普通偏好，不会写入 Apple 健康，也不会发送给Mori AI。不授权时，Mori不会显示健康指标或基于健康数据的趋势与休息建议，但专注计时、任务和记录仍可使用。你可以选择暂不授权，之后再开启。",
            en: "Zhixu can read sleep, resting heart rate, heart-rate variability (HRV), and active energy from Apple Health, including the previous seven complete days and seven comparable nights spanning midnight to establish a personal baseline. After access is enabled, it reads these categories when the app opens or returns to the foreground; you can also refresh them manually from Mori's health cards. Current Health readings and estimates are used in memory on this device for readiness trends and break suggestions. They are not added to new focus records or ordinary preferences, written to Apple Health, or sent to Mori AI. Without access, Mori won't show Health metrics or health-based trends and break suggestions, but timers, tasks and records remain available. You can decline now and enable access later from Mori.",
            ko: "知序는 Apple 건강에서 수면, 안정 시 심박수, 심박변이도(HRV), 활동 에너지 및 개인 기준선을 위한 이전 7일과 자정을 넘는 이전 7일 밤의 관련 기록을 읽을 수 있습니다. 권한을 허용하면 앱을 열거나 백그라운드에서 다시 돌아올 때 해당 항목을 읽으며, Mori의 건강 카드에서 수동으로 다시 읽을 수도 있습니다. 현재 건강 데이터와 추정값은 상태 추세 및 휴식 제안을 위해 이 기기의 메모리에서만 사용됩니다. 새 집중 기록이나 일반 환경설정에 추가하지 않으며 Apple 건강에 기록하거나 Mori AI로 전송하지 않습니다. 권한이 없으면 건강 지표와 건강 데이터 기반 추세/휴식 제안은 표시되지 않지만 타이머, 작업, 기록은 계속 사용할 수 있습니다. 지금 거절해도 나중에 Mori에서 켤 수 있습니다.",
            ja: "知序は Apple ヘルスから睡眠、安静時心拍数、心拍変動（HRV）、アクティブエネルギー、および個人基準値用の過去7日間および日付をまたぐ過去7夜の関連記録を読み取ります。アクセスを許可すると、アプリの起動時またはバックグラウンドから戻ったときに読み取り、Moriの健康カードから手動で再読み込みできます。現在の健康データと推定値は、状態の傾向と休憩提案のため端末内のメモリだけで使用します。新たな集中記録や通常の設定に追加せず、Apple ヘルスへの書き込みや Mori AI への送信も行いません。許可しない場合、健康指標や健康データに基づく傾向・休憩提案は表示されませんが、タイマー、タスク、記録は引き続き利用できます。後から Mori で有効にできます。",
            ru: "知序 может читать данные Apple Health: сон, пульс в покое, вариабельность сердечного ритма (HRV), активную энергию и соответствующие записи за предыдущие 7 полных дней и 7 ночей, включая данные по обе стороны полуночи, для личной базовой линии. После предоставления доступа приложение считывает эти категории при запуске или возвращении на передний план; их также можно обновить вручную в карточках здоровья Mori. Текущие данные и оценки здоровья используются только в памяти устройства для анализа состояния и рекомендаций по отдыху. Они не добавляются в новые записи фокуса или обычные настройки, не записываются в Apple Health и не отправляются Mori AI. Без доступа Mori не показывает показатели здоровья и основанные на них тенденции/советы об отдыхе, но таймеры, задачи и записи остаются доступны. Доступ можно включить позже."
        )
    }
    var materialSection: String { t(zh: "界面材质", en: "Appearance", ko: "화면 재질", ja: "外観スタイル", ru: "Стиль") }
    var systemFollowHint: String { t(zh: "全局跟随系统材质与层级", en: "Follows system materials globally", ko: "시스템 재질을 전역으로 따릅니다", ja: "システムの外観に連動します", ru: "Следует системному стилю") }
    var currentMaterial: String { t(zh: "当前材质", en: "Current Style", ko: "현재 재질", ja: "現在のスタイル", ru: "Текущий стиль") }
    var mottoSection: String { t(zh: "自律格言", en: "Personal Motto", ko: "나의 다짐", ja: "マイ格言", ru: "Девиз") }
    var mottoPlaceholder: String { t(zh: "替代首页左上角「知序」标题", en: "Replaces the home title", ko: "홈 제목을 대체합니다", ja: "ホームのタイトルを置換", ru: "Заменяет заголовок") }
    var mottoHelp: String { t(zh: "这段文字会显示在首页左上角，用来替代应用名称；留空则显示默认标题。", en: "This text replaces the app name in the top-left corner of the home screen. Leave it blank to use the default title.", ko: "이 문구는 홈 화면 왼쪽 상단의 앱 이름을 대체합니다. 비워 두면 기본 제목이 표시됩니다.", ja: "ホーム画面左上のアプリ名を置き換えます。空欄の場合は既定のタイトルが表示されます。", ru: "Этот текст заменяет название приложения в левом верхнем углу главного экрана. Если оставить поле пустым, будет показан заголовок по умолчанию.") }
    var themeColorSection: String { t(zh: "主题颜色", en: "Theme Color", ko: "테마 색상", ja: "テーマカラー", ru: "Цвет темы") }
    var moriColorSection: String { t(zh: "Mori 颜色", en: "Mori color", ko: "Mori 색상", ja: "Mori のカラー", ru: "Цвет Mori") }
    var moriPearlColor: String { t(zh: "珍珠色", en: "Pearl", ko: "진주색", ja: "パール", ru: "Жемчужный") }
    var moriRestorePearl: String { t(zh: "恢复默认", en: "Restore default", ko: "기본값 복원", ja: "既定に戻す", ru: "По умолчанию") }
    var moriSlateColor: String { t(zh: "雾灰", en: "Slate", ko: "슬레이트", ja: "スレート", ru: "Серый") }
    var bgColorSection: String { t(zh: "背景颜色与图片", en: "Background", ko: "배경 및 이미지", ja: "背景と画像", ru: "Фон и фото") }
    var bgPhotoIssueTitle: String { t(zh: "照片操作暂未完成", en: "Photo action not completed", ko: "사진 작업을 완료하지 못했습니다", ja: "写真の操作が完了していません", ru: "Действие с фотографией не завершено") }
    var bgPhotoReadFailed: String { t(zh: "这张本机照片暂时无法读取，记录仍保留。请再次点按重试。", en: "This local photo is temporarily unreadable. Its entry is kept. Tap it again to retry.", ko: "기기 사진을 일시적으로 읽을 수 없습니다. 항목은 유지됩니다. 다시 누르세요.", ja: "端末内の写真を一時的に読み込めません。項目は保持されています。もう一度タップしてください。", ru: "Локальное фото временно недоступно. Запись сохранена; нажмите снова.") }
    var bgPhotoDeleteFailed: String { t(zh: "尚未确认移除这张本机照片，原条目已保留。你可以再次确认删除。", en: "Removing this local photo was not confirmed. Its entry is kept. You can confirm deletion again.", ko: "사진 삭제를 확인하지 못했습니다. 항목은 유지됩니다. 다시 삭제를 확인할 수 있습니다.", ja: "端末内の写真の削除を確認できませんでした。項目は保持されています。削除を再確認できます。", ru: "Удаление локального фото не подтверждено. Запись сохранена; можно подтвердить удаление снова.") }
    var bgPhotoSaveFailed: String { t(zh: "尚未确认保存这张照片。请重新选取，或试一张较小的照片。已有照片不会被自动删除。", en: "Saving this photo was not confirmed. Select again or try a smaller photo. Existing photos will not be automatically deleted.", ko: "사진 저장을 확인하지 못했습니다. 다시 선택하거나 더 작은 사진을 사용하세요. 기존 사진은 자동으로 삭제되지 않습니다.", ja: "写真の保存を確認できませんでした。再選択するか、より小さな写真をお試しください。既存の写真は自動削除されません。", ru: "Сохранение фото не подтверждено. Выберите снова или попробуйте фото меньшего размера. Прежние фото не удаляются автоматически.") }
    var bgPhotoIndexUnavailable: String { t(zh: "照片记录暂时无法读取，原照片已保留。", en: "Photo entries are temporarily unavailable. Existing photos are kept.", ko: "사진 항목을 일시적으로 읽을 수 없습니다. 기존 사진은 유지됩니다.", ja: "写真の項目を一時的に読み込めません。既存の写真は保持されています。", ru: "Записи фото временно недоступны. Прежние фото сохранены.") }
    var bgPhotoUnavailable: String { t(zh: "照片暂不可读，点按重试", en: "Photo unavailable, tap to retry", ko: "사진을 읽을 수 없음, 다시 누르세요", ja: "写真を読み込めません。タップして再試行", ru: "Фото недоступно, нажмите для повтора") }
    var addPhoto: String { t(zh: "添加", en: "Add", ko: "추가", ja: "追加", ru: "Добавить") }
    var bgBlur: String { t(zh: "背景模糊", en: "Blur", ko: "배경 흐림", ja: "ぼかし", ru: "Размытие") }
    var languageSection: String { t(zh: "语言", en: "Language", ko: "언어", ja: "言語", ru: "Язык") }
    var customColor: String { t(zh: "自定义", en: "Custom", ko: "직접 선택", ja: "カスタム", ru: "Свой") }
    var completionReminderTitle: String { t(zh: "后台到点提醒", en: "Background timer reminders", ko: "백그라운드 타이머 알림", ja: "バックグラウンド終了通知", ru: "Фоновые напоминания таймера") }
    var completionReminderHint: String { t(
        zh: "仅在你主动开启后，实际倒计时会在设备上安排结束提醒；正计时不安排。声音跟随结束提示音开关及系统通知设置。",
        en: "When you opt in, real countdowns schedule a local end reminder. Stopwatches do not. Sound follows the completion sound switch and system notification settings.",
        ko: "직접 켠 경우 실제 카운트다운 종료 알림을 기기에서 예약합니다. 스톱워치는 제외됩니다. 소리는 완료음 및 시스템 알림 설정을 따릅니다.",
        ja: "有効にすると実際のカウントダウン終了通知を端末上で予約します。ストップウォッチは対象外です。音は終了音とシステム通知設定に従います。",
        ru: "После включения устройство планирует уведомление об окончании обратного отсчёта, но не секундомера. Звук зависит от настройки завершения и системных уведомлений.") }
    var completionReminderIntroTitle: String { t(zh: "允许倒计时结束提醒？", en: "Allow countdown reminders?", ko: "카운트다운 종료 알림을 허용할까요?", ja: "カウントダウン終了通知を許可しますか？", ru: "Разрешить напоминания об окончании?") }
    var completionReminderIntro: String { t(
        zh: "知序只为当前真实运行的专注或休息倒计时安排一次本机提醒，暂停、结束或关闭此开关后撤销未投递请求。提醒不包含任务名称、聊天或健康数据，不联网。后台声音使用系统通知音，系统权限、专注模式或其他设置可能影响何时、是否有声地送达。不授权不影响正常计时、记录和原有前台提示音。",
        en: "Zhixu schedules one local reminder for the real running focus or break countdown and cancels pending requests when paused, ended or switched off. No task name, chat or health data is included, and no network is used. Background sound uses the system notification sound; permission, Focus and other settings may affect delivery and sound. Declining leaves timers, records and foreground completion sounds available.",
        ko: "실제 진행 중인 집중 또는 휴식 카운트다운에 기기 내 알림 하나만 예약합니다. 일시 정지, 종료 또는 끄면 대기 중인 알림을 취소합니다. 작업 이름·대화·건강 정보와 네트워크는 사용하지 않습니다. 백그라운드 소리는 시스템 알림음이며 권한 및 집중 모드 등이 전달 및 소리에 영향을 줍니다. 거부해도 타이머, 기록, 기존 전경 완료음은 이용할 수 있습니다.",
        ja: "実際に動作中の集中・休憩カウントダウンに端末内通知を1件だけ予約し、一時停止、終了、オフで未配信分を取り消します。タスク名、会話、健康データ、ネットワークは使用しません。バックグラウンド音はシステム通知音です。権限や集中モード等が通知や音に影響します。拒否してもタイマー、記録、従来の前面終了音は使えます。",
        ru: "Zhixu планирует одно локальное напоминание для реально идущего обратного отсчёта фокуса или отдыха и отменяет ожидающие запросы при паузе, завершении или выключении. Названия задач, чаты и данные здоровья не включаются, сеть не используется. Фоновый звук системный; разрешения и режим фокусирования влияют на доставку и звук. Отказ не отключает таймеры, записи и прежний звук в приложении.") }
    var completionReminderContinue: String { t(zh: "继续并确认权限", en: "Continue to permission", ko: "계속하고 권한 확인", ja: "続行して許可を確認", ru: "Продолжить к разрешению") }
    var completionReminderDenied: String { t(zh: "系统尚未允许此通知。计时仍然正常；你可在系统设置授权后再启用。", en: "System notifications are not allowed. Timers still work; enable permission in Settings if you wish.", ko: "시스템 알림이 허용되지 않았습니다. 타이머는 정상이며 설정에서 권한을 허용할 수 있습니다.", ja: "システム通知は許可されていません。タイマーは引き続き利用でき、設定から許可できます。", ru: "Системные уведомления не разрешены. Таймеры работают; можно разрешить их в настройках.") }
    var completionReminderQuiet: String { t(zh: "系统可能仅安静送达；你可以从系统设置选择通知方式。", en: "The system may deliver quietly; notification presentation is managed in Settings.", ko: "시스템에서 조용히 전달할 수 있으며 설정에서 표시 방식을 변경할 수 있습니다.", ja: "システムが静かに配信する場合があります。表示方法は設定で変更できます。", ru: "Система может доставлять без звука; способ уведомления настраивается в системе.") }
    var completionReminderSettings: String { t(zh: "系统通知设置", en: "Notification Settings", ko: "시스템 알림 설정", ja: "通知設定", ru: "Настройки уведомлений") }
    var completionReminderIssue: String { t(zh: "本次提醒状态尚未确认。计时不受影响，可检查权限并重试。", en: "This reminder's state has not been confirmed. Your timer is unaffected; check permission and retry.", ko: "알림 상태를 아직 확인하지 못했습니다. 타이머는 정상입니다. 권한을 확인하고 재시도하세요.", ja: "通知の状態を確認できませんでした。タイマーに影響はありません。許可を確認して再試行してください。", ru: "Состояние напоминания пока не подтверждено. Таймер не затронут; проверьте разрешение и повторите попытку.") }
    var completionSound: String { t(zh: "结束提示音", en: "Completion Sound", ko: "완료 알림음", ja: "終了サウンド", ru: "Звук завершения") }
    func soundName(_ key: String) -> String {
        switch key {
        case "crisp": return t(zh: "清脆", en: "Crisp", ko: "맑은음", ja: "クリア", ru: "Звонкий")
        case "drop": return t(zh: "水滴", en: "Drop", ko: "물방울", ja: "ドロップ", ru: "Капля")
        case "bell": return t(zh: "轻铃", en: "Bell", ko: "벨", ja: "ベル", ru: "Колокол")
        case "soft": return t(zh: "柔和", en: "Soft", ko: "부드러움", ja: "ソフト", ru: "Мягкий")
        default: return key
        }
    }
    func swatchName(_ id: String, fallback: String) -> String {
        switch id {
        case "auto": return t(zh: "自动", en: "Auto", ko: "자동", ja: "自動", ru: "Авто")
        case "ocean": return t(zh: "海蓝", en: "Ocean", ko: "오션", ja: "オーシャン", ru: "Океан")
        case "mist": return t(zh: "雾蓝", en: "Mist", ko: "미스트", ja: "ミスト", ru: "Туман")
        case "mint": return t(zh: "薄荷", en: "Mint", ko: "민트", ja: "ミント", ru: "Мята")
        case "iris": return t(zh: "鸢尾", en: "Iris", ko: "아이리스", ja: "アイリス", ru: "Ирис")
        case "peach": return t(zh: "暖桃", en: "Peach", ko: "피치", ja: "ピーチ", ru: "Персик")
        case "blue": return t(zh: "湛蓝", en: "Blue", ko: "블루", ja: "ブルー", ru: "Синий")
        case "teal": return t(zh: "青碧", en: "Teal", ko: "틸", ja: "ティール", ru: "Бирюза")
        case "green": return t(zh: "森绿", en: "Green", ko: "그린", ja: "グリーン", ru: "Зелёный")
        case "purple": return t(zh: "星紫", en: "Purple", ko: "퍼플", ja: "パープル", ru: "Фиол.")
        case "orange": return t(zh: "琥珀", en: "Amber", ko: "앰버", ja: "アンバー", ru: "Янтарь")
        case "rose": return t(zh: "绯红", en: "Rose", ko: "로즈", ja: "ローズ", ru: "Розовый")
        default: return fallback
        }
    }

    // MARK: Readiness strings
    var readinessCardTitle: String { t(zh: "今天状态", en: "Today's Readiness", ko: "오늘 상태", ja: "今日の状態", ru: "Состояние") }
    var assistantLabel: String { t(zh: "沐芽 · 专注伙伴", en: "Mori · Focus buddy", ko: "Mori · 집중 파트너", ja: "Mori · 集中パートナー", ru: "Mori · помощник фокуса") }
    var moriSpaceIntro: String { t(zh: "沐芽会结合你的专注记录、精力与状态变化，逐步理解你的个人节奏。它不会催促或评判你：专注时安静陪伴，你需要时可以向它表达或提问。", en: "Mori uses your focus history and the changes in your energy and readiness to understand your personal rhythm over time. It does not rush or judge you: it stays quiet while you focus and is here when you want to reflect or ask a question.", ko: "Mori는 집중 기록과 에너지 및 컨디션의 변화를 바탕으로 당신만의 리듬을 조금씩 이해합니다. 재촉하거나 평가하지 않으며, 집중할 때는 조용히 곁에 있고 필요할 때 이야기를 나눌 수 있습니다.", ja: "Moriは集中記録やエネルギー、コンディションの変化から、あなた自身のリズムを少しずつ理解します。急かしたり評価したりせず、集中中は静かに寄り添い、必要なときに気持ちや質問を伝えられます。", ru: "Mori постепенно изучает ваш ритм по истории фокус-сессий, уровню энергии и изменениям самочувствия. Он не торопит и не оценивает: спокойно рядом во время фокуса и готов выслушать, когда это нужно.") }
    var moriChatTitle: String { t(zh: "和沐芽聊聊", en: "Talk with Mori", ko: "Mori와 대화하기", ja: "Moriと話す", ru: "Поговорить с Mori") }
    var moriChatPlaceholder: String { t(zh: "输入你想问沐芽的内容…", en: "Ask Mori something…", ko: "Mori에게 물어보세요…", ja: "Moriへの質問を入力…", ru: "Задайте вопрос Mori…") }
    var moriOfflineTitle: String { t(zh: "设备端建议", en: "On-device suggestions", ko: "기기 내 제안", ja: "端末内の提案", ru: "Советы на устройстве") }
    var moriOfflineHint: String { t(zh: "离线识别中英文专注、任务与复盘问题，参考近七天专注总量、中断次数和待办数量。不会读取健康数据或上传聊天，不是通用聊天模型。", en: "Offline Chinese/English focus, task and review suggestions use seven-day focus totals, interruptions and pending task count. No health data or chat is uploaded; not a general chat model.", ko: "중국어·영어 집중 및 과제 제안. 최근 7일 집중 기록과 중단·미완료 수만 사용하며 건강 데이터나 대화를 전송하지 않습니다.", ja: "中国語・英語の集中・タスクに対応。過去7日の集中時間、中断数、未完了数を端末内のみで利用し、健康情報や会話は送信しません。", ru: "Офлайн-советы на китайском и английском. Используются итоги за семь дней, число прерываний и задач; сообщения и данные о здоровье не отправляются.") }
    var moriOfflineNote: String { t(zh: "设备端 · 不上传消息或健康数据", en: "On-device · No messages or health data uploaded", ko: "기기 내 처리 · 데이터 전송 없음", ja: "端末内処理 · データ送信なし", ru: "На устройстве · без отправки данных") }
    var moriChatPreparing: String { t(zh: "在线消息发给已选服务，不自动附带健康或专注数据。", en: "Online messages go to the chosen service. Health and focus data are not attached.", ko: "온라인 메시지는 선택한 서비스로 전송되며 건강·집중 데이터는 자동 첨부되지 않습니다.", ja: "オンラインメッセージは選択したサービスへ送信され、健康・集中データは自動添付されません。", ru: "Онлайн-сообщения отправляются выбранному сервису без автоматического добавления данных о здоровье и фокусе.") }
    var moriAIConsentTitle: String { t(zh: "必要时联网授权", en: "Online assistance permission", ko: "필요한 경우 온라인 권한", ja: "必要時のオンライン許可", ru: "Разрешение на онлайн-помощь") }
    var moriAutoPermissionAllow: String { t(zh: "允许必要时联网", en: "Allow when needed", ko: "필요할 때 허용", ja: "必要時に許可", ru: "Разрешить при необходимости") }
    var moriAIConsentGranted: String { t(zh: "本机优先；必要时可向当前服务发送", en: "Local first; online assistance allowed when needed", ko: "기기 내 우선, 필요 시 현재 서비스 허용", ja: "端末内を優先、必要時のみ現在のサービスを許可", ru: "Сначала локально, онлайн только при необходимости") }
    var moriAIConsentPending: String { t(zh: "当前仅本机处理", en: "Currently on-device only", ko: "현재 기기 내 처리만 가능", ja: "現在は端末内のみ", ru: "Сейчас только на устройстве") }
    var moriAIConsentRevoke: String { t(zh: "撤销授权", en: "Revoke", ko: "권한 취소", ja: "許可を取り消す", ru: "Отозвать") }
    var moriAIConsentHint: String { t(zh: "发送前会说明实际接收方及处理方式；更换服务需要再次同意。撤销只停止今后的在线发送，不会删除服务端已有数据。", en: "The actual recipient and processing are explained before sending. A new service requires fresh permission. Revoking stops future online sending, not past service-side data.", ko: "전송 전 실제 수신자와 처리 방식을 안내합니다. 서비스를 변경하면 새 동의가 필요합니다. 철회는 이후 전송만 중단하며 서버의 기존 데이터는 삭제하지 않습니다.", ja: "送信前に実際の送信先と処理方法を説明します。サービス変更時は再同意が必要です。取り消しは今後の送信を止めるもので、サーバー上の過去のデータは削除しません。", ru: "Перед отправкой объясняются получатель и обработка. Новый сервис требует нового согласия. Отзыв прекращает будущие отправки, но не удаляет прежние данные на сервере.") }
    var moriAIConsentDialogTitle: String { t(zh: "允许沐芽在本机无法可靠回答时联网？", en: "Allow online assistance when Mori cannot answer locally?", ko: "기기 내에서 답변하기 어려울 때 온라인 이용을 허용할까요?", ja: "端末内で回答できないときにオンライン利用を許可しますか？", ru: "Разрешить онлайн-помощь, если локальный ответ невозможен?") }
    func moriAIConsentDialogMessage(endpoint: String) -> String {
        let known = endpoint == MoriAIService.defaultEndpoint
        let recipient = known
            ? t(zh: "接收方：知序的 Cloudflare Worker（转交 DeepSeek 生成回复）。", en: "Recipient: Zhixu's Cloudflare Worker, which forwards messages to DeepSeek for replies.", ko: "수신자: Zhixu의 Cloudflare Worker이며 DeepSeek에 메시지를 전달합니다.", ja: "送信先：知序の Cloudflare Worker（返信生成のため DeepSeek に転送）。", ru: "Получатель: Cloudflare Worker Zhixu, передающий сообщения DeepSeek для ответа.")
            : t(zh: "接收方：你设置的自定义服务。知序无法验证其后端、保存期限或后续分享。", en: "Recipient: your custom service. Zhixu cannot verify its backend, retention, or onward sharing.", ko: "수신자: 사용자 지정 서비스입니다. 백엔드, 보관 기간, 추가 공유를 Zhixu는 확인할 수 없습니다.", ja: "送信先：指定したカスタムサービス。知序はそのバックエンド、保存期間、再共有を確認できません。", ru: "Получатель: ваш пользовательский сервис. Zhixu не может проверить его обработку, хранение и передачу дальше.")
        let transport = known
            ? t(zh: "默认 Worker 使用来源 IP 限制请求频率。云服务可能保留消息或连接元数据，实际保留期限未核实。", en: "The default Worker uses the source IP to rate-limit requests. Cloud services may retain messages or connection metadata; actual retention has not been verified.", ko: "기본 Worker는 출발지 IP로 요청을 제한합니다. 클라우드는 메시지나 연결 메타데이터를 보관할 수 있으며 기간은 확인되지 않았습니다.", ja: "既定の Worker は送信元 IP で頻度を制限します。クラウドでメッセージや接続情報が保持される可能性があり、期間は未確認です。", ru: "Worker по умолчанию ограничивает частоту по IP. Облачные сервисы могут хранить сообщения и метаданные; срок не подтверждён.")
            : t(zh: "自定义网络服务会处理连接元数据（例如 IP），也可能保留你发出的内容。", en: "The custom network service handles connection metadata such as IP and may retain your messages.", ko: "사용자 지정 네트워크 서비스는 IP 등 연결 정보를 처리하고 메시지를 저장할 수 있습니다.", ja: "カスタムネットワークサービスは IP などの接続情報を処理し、メッセージを保持する可能性があります。", ru: "Пользовательский сетевой сервис обрабатывает данные подключения, например IP, и может хранить сообщения.")
        let body = t(zh: "只发送你确认发出的在线消息和同一接收方近期的线上上下文（最多20条）。本机模式的内容、更旧的未标记记录及其他服务的对话不会上传。不会自动附带健康、专注或任务数据；请勿输入不必要的敏感信息。", en: "Only the online message you choose to send and recent online context for the same recipient (up to 20 messages) are sent. On-device, untagged legacy and other-service history stays local. Health, focus and task records are not attached automatically. Avoid unnecessary sensitive information.", ko: "직접 보낸 온라인 메시지와 같은 수신자의 최근 온라인 대화(최대 20개)만 전송됩니다. 기기 내 대화, 이전 미분류 기록, 다른 서비스 기록은 전송하지 않습니다. 건강·집중·과제 데이터는 첨부되지 않습니다. 민감한 정보 입력을 피하세요.", ja: "送信を確認したオンラインメッセージと同じ送信先の直近のオンライン会話（最大20件）のみ送ります。端末内、送信先未記録、他のサービスの履歴は送られません。健康・集中・タスク情報は自動添付しません。不要な機微情報の入力は避けてください。", ru: "Отправляются только выбранное онлайн-сообщение и недавний онлайн-контекст тому же получателю (до 20 сообщений). Локальные, прежние без отметки и чужие сервису записи не отправляются. Здоровье, фокус и задачи автоматически не добавляются. Избегайте лишних чувствительных данных.")
        let choice = t(zh: "你可以拒绝，继续使用设备端建议，也可在设置撤销。清除本机记录不等于删除已发送内容。", en: "You can decline and use on-device suggestions, or revoke in Settings. Clearing local history does not erase sent content from a service.", ko: "거부하고 기기 내 제안을 이용하거나 설정에서 철회할 수 있습니다. 로컬 삭제는 서버 데이터를 지우지 않습니다.", ja: "拒否して端末内提案を使い続けたり、設定から取り消せます。端末の履歴削除は送信済みの内容を削除するものではありません。", ru: "Можно отказаться и использовать локальные советы или отозвать согласие в настройках. Локальная очистка не удаляет отправленные данные.")
        let automaticScope = t(zh: "沐芽先尝试本机模型，仅当无法可靠回答时才考虑联网。授权适用于本次（如有）及以后你主动发送且确有必要的消息；拒绝则提供本机可用建议。", en: "Mori tries on-device models first. Permission applies to this message, if any, and future messages you deliberately send when online help is necessary. Declining keeps available on-device suggestions.", ko: "기기 내 모델을 먼저 사용합니다. 이 메시지와 이후 직접 보낸 메시지 중 온라인 도움이 필요한 경우만 허용합니다. 거부해도 기기 내 제안을 이용할 수 있습니다.", ja: "端末内モデルを優先します。許可は今回のメッセージ（ある場合）と今後自分で送信する必要時のメッセージに適用されます。拒否しても端末内提案を利用できます。", ru: "Сначала используется локальная модель. Согласие относится к этому сообщению, если оно есть, и к будущим отправленным вами сообщениям, когда онлайн-помощь необходима. При отказе доступны локальные советы.")
        return [automaticScope, recipient, endpoint, body, transport, choice].joined(separator: "\n\n")
    }
    var privacyDataTitle: String { t(zh: "隐私与数据", en: "Privacy & data", ko: "개인 정보 및 데이터", ja: "プライバシーとデータ", ru: "Конфиденциальность и данные") }
    var privacyLocalRecords: String { t(
        zh: "专注记录、任务和设置保存在本机。任务标题与计时可经系统小组件和实时活动显示；敏感内容遵循你的系统隐私设置。Mori 不会自动将这些记录发送给联网服务。本机专注和任务记录保留系统备份机制；你可以逐条删除任务与专注记录。",
        en: "Focus records, tasks and settings stay on this device. Task titles and timers may appear in system widgets and Live Activities; sensitive content follows your system privacy settings. Mori does not automatically send these records to online services. Focus and task records retain system backup behavior, and you can delete individual tasks and sessions.",
        ko: "집중 기록, 작업 및 설정은 기기 내에 저장됩니다. 작업 제목과 타이머는 시스템 위젯 및 실시간 현황에 나타날 수 있으며 민감한 내용은 시스템 개인 정보 설정을 따릅니다. Mori는 이러한 기록을 온라인에 자동 전송하지 않습니다. 집중과 작업 기록은 시스템 백업 정책을 유지하며 개별 항목을 삭제할 수 있습니다.",
        ja: "集中記録、タスク、設定は端末内に保存されます。タスク名やタイマーはシステムのウィジェットとライブアクティビティに表示される場合があり、機密情報はシステムのプライバシー設定に従います。Moriはこれらの記録をオンラインサービスへ自動送信しません。集中とタスクの記録はシステムのバックアップ方式を維持し、個別に削除できます。",
        ru: "Записи фокуса, задачи и настройки хранятся на устройстве. Названия задач и таймеры могут отображаться в системных виджетах и Live Activities; чувствительные сведения следуют системным настройкам приватности. Mori не отправляет эти записи в сетевые сервисы автоматически. Записи фокуса и задач используют системное резервное копирование; отдельные задачи и сеансы можно удалить."
    ) }
    var privacyRecoveryCopies: String { t(
        zh: "为避免丢失旧数据，无法核实的恢复原件会保留在本机。逐条删除不会删除这些恢复原件或以前的系统备份。背景照片是本机处理后的副本，也可能随系统备份保存。",
        en: "Unverified recovery originals stay on this device to avoid losing older data. Deleting an individual record does not erase those originals or earlier system backups. Local background photo copies may also be included in system backups.",
        ko: "이전 데이터 손실을 막기 위해 확인되지 않은 복구 원본은 기기에 보관합니다. 개별 기록을 삭제해도 이 원본이나 이전 시스템 백업은 지워지지 않습니다. 기기 내 배경 사진 사본도 시스템 백업에 포함될 수 있습니다.",
        ja: "古いデータの消失を防ぐため、確認できない復旧用の原本は端末内に保持します。個別の記録を削除しても、その原本や過去のバックアップは削除されません。端末内の背景写真のコピーもシステムバックアップに含まれる場合があります。",
        ru: "Непроверенные исходники восстановления остаются на устройстве, чтобы не потерять старые данные. Удаление отдельной записи не стирает эти исходники или прежние резервные копии. Локальные копии фоновых фотографий также могут входить в резервные копии системы."
    ) }
    var dataExportTitle: String { t(zh: "导出专注记录与任务", en: "Export focus records and tasks", ko: "집중 기록 및 작업 내보내기", ja: "集中記録とタスクをエクスポート", ru: "Экспорт записей фокуса и задач") }
    var dataExportScope: String { t(
        zh: "导出当前已保存的专注记录、任务名称与分类、时间及普通任务属性（JSON）。不包含健康数据、状态或思考负荷值、Mori 对话、照片、设置和恢复原件。这不是完整备份。你填写的文字可能含有私人信息；保存位置由你选择，如选择云盘可能同步，知序不会自动上传。",
        en: "Export saved focus records, task names and categories, times and ordinary task details as JSON. Health data, readiness and cognitive-load values, Mori chats, photos, settings and recovery originals are excluded. This is not a full backup. Your own text may be private; you choose where to save it, and a cloud location may sync it. Zhixu does not upload it automatically.",
        ko: "저장된 집중 기록, 작업 이름과 분류, 시간 및 일반 작업 속성을 JSON으로 내보냅니다. 건강 데이터, 상태 및 인지 부하 값, Mori 대화, 사진, 설정과 복구 원본은 제외됩니다. 전체 백업이 아닙니다. 직접 입력한 글에는 개인 정보가 있을 수 있습니다. 저장 위치를 직접 선택하며 클라우드를 선택하면 동기화될 수 있습니다. Zhixu는 자동으로 업로드하지 않습니다.",
        ja: "保存済みの集中記録、タスク名と分類、時間および通常のタスク属性をJSONで書き出します。健康データ、状態・思考負荷の値、Moriの会話、写真、設定、復旧用原本は含みません。完全なバックアップではありません。入力した文章に個人情報が含まれる場合があります。保存先は自分で選び、クラウドを選ぶと同期される場合があります。知序は自動アップロードしません。",
        ru: "Экспорт сохранённых записей фокуса, названий и категорий задач, времени и обычных свойств задач в JSON. Данные здоровья, оценки состояния и нагрузки, чаты Mori, фото, настройки и исходники восстановления исключены. Это не полная резервная копия. Введённый вами текст может быть личным; вы выбираете место сохранения. Облачное хранилище может синхронизировать файл. Zhixu не загружает его автоматически."
    ) }
    var dataExportUnavailable: String { t(
        zh: "暂时无法完整读取已保存的数据，未准备导出。原记录保留，请稍后重试。",
        en: "Saved data could not be read in full, so no export was prepared. Your records are retained. Try again later.",
        ko: "저장된 데이터를 모두 읽지 못해 내보내기를 준비하지 않았습니다. 기록은 유지됩니다. 잠시 후 다시 시도하세요.",
        ja: "保存済みのデータを完全に読み込めなかったため、書き出しを準備しませんでした。記録は保持されています。後で再試行してください。",
        ru: "Не удалось полностью прочитать сохранённые данные, поэтому экспорт не подготовлен. Записи сохранены. Повторите позже."
    ) }
    var dataExportFailed: String { t(
        zh: "系统未确认文件保存成功。原记录不受影响，可重新选择位置。",
        en: "The system did not confirm that the file was saved. Your records are unchanged; you can choose a location again.",
        ko: "시스템에서 파일 저장 성공을 확인하지 못했습니다. 기존 기록은 변경되지 않았으며 저장 위치를 다시 선택할 수 있습니다.",
        ja: "ファイルの保存成功をシステムが確認できませんでした。元の記録に変更はありません。保存先を再選択できます。",
        ru: "Система не подтвердила сохранение файла. Записи не изменены, можно снова выбрать место."
    ) }
    var dataExportSaved: String { t(zh: "已保存导出副本", en: "Export copy saved", ko: "내보내기 사본 저장됨", ja: "書き出したコピーを保存しました", ru: "Экспортная копия сохранена") }
    var privacyHealthControl: String { t(
        zh: "你可以在 Mori 健康卡片停止知序读取，也可在 Apple 健康的应用访问设置撤销系统权限。知序不删除 Apple 健康中的原始记录；不授权不影响专注、任务和记录。当前健康读取及其推断不再写入新的专注记录或普通偏好。较早版本可能保留粗略状态值或早期备份，现有历史不会被自动删除；知序无法确认或删除以前的系统备份。",
        en: "Stop Zhixu from reading Health in Mori's health cards, or revoke system access in Apple Health's app access settings. Zhixu does not delete original Apple Health records. Declining does not block focus, tasks or records. Current Health readings and estimates are not added to new focus records or ordinary preferences. Earlier versions may have stored a coarse readiness value or included it in backups. Existing history is not erased automatically; Zhixu cannot verify or remove earlier system backups.",
        ko: "Mori의 건강 카드에서 데이터 읽기를 중지하거나 Apple 건강의 앱 접근 설정에서 시스템 권한을 철회할 수 있습니다. Zhixu는 Apple 건강의 원본 기록을 삭제하지 않습니다. 권한이 없어도 집중, 작업 및 기록을 이용할 수 있습니다. 현재 건강 데이터와 추정값은 새 집중 기록이나 일반 환경설정에 추가하지 않습니다. 이전 버전에는 간단한 상태값이나 백업이 남아 있을 수 있습니다. 기존 기록은 자동으로 삭제하지 않으며 이전 시스템 백업을 확인하거나 삭제할 수 없습니다.",
        ja: "Moriの健康カードで読み取りを停止するか、Apple ヘルスのアプリのアクセス設定で権限を取り消せます。知序はApple ヘルスの元の記録を削除しません。許可しなくても集中、タスク、記録を利用できます。現在の健康データと推定値は、新たな集中記録や通常の設定に追加しません。以前のバージョンには簡易的な状態値やバックアップが残っている可能性があります。既存の履歴を自動削除せず、過去のシステムバックアップを確認・削除することもできません。",
        ru: "Остановить чтение можно в карточках здоровья Mori или отозвать системный доступ в настройках приложений Apple Health. Zhixu не удаляет исходные записи Apple Health. Отказ не мешает фокусу, задачам и записям. Текущие данные и оценки здоровья не добавляются в новые записи фокуса или обычные настройки. В прежних версиях могли сохраниться общая оценка состояния или резервные копии. История не удаляется автоматически; прежние системные копии не могут быть проверены или удалены приложением."
    ) }
    var moriInvalidEndpoint: String { t(zh: "请先填写有效的 HTTPS 服务地址。", en: "Enter a valid HTTPS service URL first.", ko: "유효한 HTTPS 서비스 주소를 입력하세요.", ja: "有効な HTTPS サービスURLを入力してください。", ru: "Сначала введите действительный HTTPS-адрес сервиса.") }
    var moriHistoryTitle: String { t(zh: "本机对话记录", en: "Local conversation history", ko: "기기 내 대화 기록", ja: "端末内の会話履歴", ru: "Локальная история") }
    var moriHistoryHint: String { t(zh: "本机记录使用系统文件保护，新记录设置为不进入系统备份。可能独有的旧暂存会保留，只有你确认清除时才尝试删除安全的本机副本。已发送到服务的内容或之前存在的备份不会随本机清除而删除。", en: "Local history uses system file protection; new records are marked to be excluded from system backups. Potentially unique staging copies are retained unless you confirm local clearing. Clearing this device does not erase sent content or earlier backups.", ko: "기기 내 기록은 시스템 파일 보호를 사용하며 새 기록은 시스템 백업에서 제외되도록 설정됩니다. 고유 데이터일 수 있는 임시 사본은 기기 내 삭제를 확인하기 전까지 유지합니다. 전송된 내용이나 이전 백업은 삭제되지 않습니다.", ja: "端末内履歴はシステムのファイル保護を使用し、新規記録はバックアップ対象外に設定します。固有のデータを含む可能性がある一時コピーは、端末内の削除を確認するまで保持します。送信済み内容や古いバックアップは削除されません。", ru: "Локальная история использует системную защиту файлов; новые записи помечены для исключения из резервных копий. Возможно уникальные временные копии сохраняются до вашего подтверждения очистки. Очистка устройства не удаляет отправленные данные и прежние копии.") }
    var moriHistoryClear: String { t(zh: "清除本机对话", en: "Clear local history", ko: "기기 내 대화 삭제", ja: "端末内履歴を削除", ru: "Очистить историю") }
    var moriHistoryClearTitle: String { t(zh: "清除本机 Mori 对话？", en: "Clear Mori history on this device?", ko: "이 기기의 Mori 대화를 삭제할까요?", ja: "この端末の Mori 履歴を削除しますか？", ru: "Очистить историю Mori на устройстве?") }
    var moriHistoryClearMessage: String { t(zh: "删除本机已保存的 Mori 消息和当前未发送草稿，不能撤销。不会影响专注记录、任务、健康数据、角色颜色或在线授权，也不会删除服务端已有内容及以前的系统备份。", en: "Permanently remove Mori messages saved here and the unsent draft. Focus records, tasks, Health data, avatar color and online permission stay unchanged. This cannot erase service-side copies or earlier system backups.", ko: "기기에 저장된 Mori 메시지와 미전송 초안을 복구할 수 없게 삭제합니다. 집중·과제·건강·캐릭터 색상과 온라인 권한은 유지되며 서버 복사본과 이전 백업은 삭제되지 않습니다.", ja: "この端末の Mori メッセージと未送信の下書きを元に戻せない形で削除します。集中記録、タスク、健康データ、色、オンライン許可は変わりません。サーバー上の内容や以前のバックアップは削除されません。", ru: "Безвозвратно удалить сохранённые здесь сообщения Mori и черновик. Записи фокуса, задачи, здоровье, цвет и онлайн-разрешение сохранятся. Серверные копии и прежние резервные копии не удаляются.") }
    var moriHistoryUnavailable: String { t(zh: "本机对话暂时无法读取，原记录未覆盖；请重试。", en: "Local history is temporarily unreadable. Existing records were not overwritten; retry.", ko: "기록을 읽을 수 없습니다. 기존 기록은 유지됩니다. 다시 시도하세요.", ja: "端末内履歴を読み込めません。既存記録は上書きしていません。再試行してください。", ru: "История временно недоступна. Прежние записи не перезаписаны; повторите попытку.") }
    var moriHistorySaveFailed: String { t(zh: "本机对话暂未保存，请重试；当前内容仍保留。", en: "Local history has not been saved yet; retry. Current contents are retained.", ko: "기록이 아직 저장되지 않았습니다. 현재 내용은 유지됩니다. 다시 시도하세요.", ja: "端末内に保存できていません。現在の内容は保持しています。再試行してください。", ru: "История пока не сохранена; повторите попытку. Текущее содержимое сохранено в памяти.") }
    var moriHistoryClearFailed: String { t(zh: "未能确认本机清除，请重试；当前记录未主动抹去。", en: "Local deletion was not confirmed. Retry; current records have not been deliberately discarded.", ko: "로컬 삭제를 확인하지 못했습니다. 다시 시도하세요. 현재 기록은 의도적으로 지워지지 않았습니다.", ja: "端末内の削除を確認できませんでした。再試行してください。現在の記録を意図的に消去していません。", ru: "Локальное удаление не подтверждено. Повторите попытку; текущие записи не были намеренно отброшены.") }
    var moriHistoryClearResidue: String { t(
        zh: "此前确认的本机对话已清空，但未能确认旧暂存副本已全部清除。可再次确认清除；知序不会自动恢复已清空的消息。",
        en: "The previously confirmed local history was cleared, but removal of every staging copy could not be confirmed. You can confirm clearing again; Zhixu will not restore the cleared messages automatically.",
        ko: "이전에 삭제를 확인한 기기 내 기록은 지웠지만 모든 임시 사본 삭제를 확인하지 못했습니다. 삭제를 다시 확인할 수 있으며 지운 메시지를 자동으로 복원하지 않습니다.",
        ja: "以前に確認した端末内の履歴は削除しましたが、すべての一時コピーが削除されたか確認できませんでした。もう一度削除を確認できます。消去したメッセージを自動復元することはありません。",
        ru: "Ранее подтверждённая локальная история очищена, но удаление всех временных копий не подтверждено. Можно снова подтвердить очистку; сообщения автоматически не восстановятся."
    ) }
    var moriHistoryRetry: String { t(zh: "重试", en: "Retry", ko: "다시 시도", ja: "再試行", ru: "Повторить") }
    var moriHistoryEmpty: String { t(zh: "暂无本机对话记录", en: "No local conversation history", ko: "기기 내 대화 기록 없음", ja: "端末内の会話履歴なし", ru: "Локальная история пуста") }
    var moriAIConsentAgree: String { t(zh: "允许必要时联网并发送本次消息", en: "Allow when needed and send this message", ko: "필요 시 허용하고 이 메시지 보내기", ja: "必要時に許可し今回のメッセージを送信", ru: "Разрешить при необходимости и отправить сообщение") }
    var moriAIConsentCancel: String { t(zh: "仅在设备上处理", en: "Keep on-device only", ko: "기기 내에서만 처리", ja: "端末内のみで処理", ru: "Только на устройстве") }
    var moriAIEndpointTitle: String { t(zh: "沐芽 AI 服务地址", en: "Mori AI service URL", ko: "Mori AI 서비스 주소", ja: "Mori AI サービス URL", ru: "Адрес сервиса Mori AI") }
    var moriAIEndpointPlaceholder: String { t(zh: "https://你的 Worker 地址", en: "https://your-worker-url", ko: "https://worker-주소", ja: "https://workerのURL", ru: "https://адрес-worker") }
    var moriAIEndpointHint: String { t(zh: "填写已部署的安全代理地址，不要填写 API Key。", en: "Enter your deployed secure proxy URL. Never enter an API key here.", ko: "배포한 보안 프록시 URL을 입력하세요. API Key는 입력하지 마세요.", ja: "デプロイ済みの安全なプロキシURLを入力してください。API Keyは入力しないでください。", ru: "Укажите URL защищённого прокси. Не вводите сюда API-ключ.") }
    var moriCloseLabel: String { t(zh: "关闭沐芽对话", en: "Close Mori", ko: "Mori 닫기", ja: "Moriを閉じる", ru: "Закрыть Mori") }
    var moriSendLabel: String { t(zh: "发送消息", en: "Send message", ko: "메시지 보내기", ja: "メッセージを送信", ru: "Отправить сообщение") }
    var moriSettingsTitle: String { t(zh: "Mori 行为", en: "Mori Behavior", ko: "Mori 행동", ja: "Mori の行動", ru: "Поведение Mori") }
    var moriQuietModeTitle: String { t(zh: "安静模式", en: "Quiet Mode", ko: "조용한 모드", ja: "静音モード", ru: "Тихий режим") }
    var moriQuietModeHint: String { t(zh: "减少自主动作，只保留安静陪伴；专注时始终不会主动打扰。", en: "Reduce autonomous gestures and keep Mori quietly present. Mori never interrupts an active focus session.", ko: "자율 동작을 줄이고 조용히 곁에 머뭅니다. 집중 중에는 방해하지 않습니다.", ja: "自発的な動きを減らし、静かに寄り添います。集中中に邪魔することはありません。", ru: "Меньше самостоятельных движений, больше спокойного присутствия. Во время фокуса Mori не отвлекает.") }
    var moriAutonomousTitle: String { t(zh: "自主动作", en: "Autonomous Gestures", ko: "자율 동작", ja: "自発的な動き", ru: "Самостоятельные жесты") }
    var moriAutonomousHint: String { t(zh: "允许 Mori 自主轻柔活动，并根据近期设备端专注记录，在开始前提供可忽略的时长建议。", en: "Allow gentle autonomous movement and optional duration suggestions before focus, based on recent on-device records.", ko: "부드러운 자율 동작과 최근 기기 내 기록을 바탕으로 집중 전 선택형 시간 제안을 허용합니다.", ja: "穏やかな自発動作と、端末内の最近の記録に基づく集中前の任意の時間提案を許可します。", ru: "Разрешает мягкие самостоятельные движения и необязательные советы по длительности перед фокусом на основе локальных записей.") }
    var assistantTouchHint: String { t(zh: "轻点沐芽，让它回应你", en: "Tap Mori to interact", ko: "Mori를 탭해 상호작용하세요", ja: "Moriをタップしてふれあいましょう", ru: "Коснитесь Mori, чтобы взаимодействовать") }
    func moriActionDescription(_ action: MoriAction) -> String {
        switch action {
        case .quietIdle: return t(zh: "安静地待在你身边", en: "Quietly here with you", ko: "조용히 곁에 있어요", ja: "静かにそばにいます", ru: "Тихо рядом с вами")
        case .breathe: return t(zh: "轻轻呼吸", en: "Breathing softly", ko: "천천히 숨 쉬어요", ja: "静かに呼吸しています", ru: "Спокойно дышит")
        case .blink: return t(zh: "眨眨眼睛", en: "A gentle blink", ko: "살짝 눈을 깜빡여요", ja: "そっとまばたき", ru: "Мягко моргает")
        case .observe: return t(zh: "安静地观察周围", en: "Quietly observing", ko: "주변을 조용히 살펴봐요", ja: "静かに周りを見ています", ru: "Спокойно наблюдает")
        case .curiousLook: return t(zh: "好奇地看看四周", en: "Curiously looking around", ko: "호기심 있게 둘러봐요", ja: "興味深そうに見回します", ru: "С любопытством оглядывается")
        case .stretch: return t(zh: "舒展一下身体", en: "Stretching a little", ko: "몸을 쭉 펴고 있어요", ja: "体を伸ばしています", ru: "Немного потягивается")
        case .settle: return t(zh: "安定下来", en: "Settling into a calm rhythm", ko: "차분한 리듬으로 안정돼요", ja: "穏やかなリズムに落ち着きます", ru: "Переходит к спокойному ритму")
        case .acknowledgeTouch: return t(zh: "回应你的触碰", en: "Responding to your touch", ko: "터치에 반응하고 있어요", ja: "触れたことに応えています", ru: "Откликается на прикосновение")
        case .supportivePresence: return t(zh: "陪你专注，不打扰", en: "Here while you focus", ko: "집중하는 동안 조용히 곁에 있어요", ja: "集中するあなたのそばで静かに", ru: "Рядом, пока вы сосредоточены")
        case .rest: return t(zh: "休息一会儿", en: "Taking a quiet rest", ko: "잠시 쉬고 있어요", ja: "少し休んでいます", ru: "Немного отдыхает")
        }
    }
    func assistantTouchResponse(_ sequence: Int) -> String {
        switch (sequence - 1) % 3 {
        case 0:
            return t(zh: "我在这里，陪你按自己的节奏来。", en: "I'm here. We can go at your pace.", ko: "여기 있어요. 당신의 속도에 맞출게요.", ja: "ここにいます。あなたのペースで大丈夫。", ru: "Я рядом. Давайте в вашем темпе.")
        case 1:
            return t(zh: "收到你的轻轻一碰。", en: "I felt that gentle hello.", ko: "살짝 인사해 준 거 느꼈어요.", ja: "そっと触れてくれたの、わかりました。", ru: "Я почувствовал ваше лёгкое прикосновение.")
        default:
            return t(zh: "我们休息一下，或者继续下一步，都可以。", en: "We can rest or take the next small step.", ko: "잠시 쉬어도, 다음 한 걸음을 가도 좋아요.", ja: "少し休んでも、次の一歩へ進んでも大丈夫。", ru: "Можно отдохнуть или сделать следующий шаг.")
        }
    }
    func assistantMessage(_ level: ReadinessLevel) -> String {
        switch level {
        case .low: return t(zh: "今天先慢一点。把目标缩小，完成第一步就很好。", en: "Take it gently today. Make the goal smaller; one step is enough.", ko: "오늘은 천천히. 목표를 줄이고 첫 단계만 해도 충분해요.", ja: "今日はゆっくり。目標を小さくして、最初の一歩で十分です。", ru: "Сегодня не спешите. Уменьшите цель — одного шага достаточно.")
        case .moderate: return t(zh: "状态平稳，选一件重要的事，专心做一会儿。", en: "You're steady. Pick one important thing and give it your attention.", ko: "안정적인 상태예요. 중요한 일 하나에 집중해 봐요.", ja: "安定しています。大切なことを一つ選んで集中しましょう。", ru: "Состояние ровное. Выберите одно важное дело.")
        case .high: return t(zh: "状态不错！趁着这股劲，把重要任务向前推进。", en: "You're feeling good! Use the momentum on something important.", ko: "컨디션이 좋아요! 중요한 일을 앞으로 밀어 보세요.", ja: "調子がいいですね！大切なタスクを進めましょう。", ru: "Вы в хорошей форме! Продвиньте важную задачу.")
        }
    }
    func readinessLevelLabel(_ level: ReadinessLevel) -> String {
        switch level {
        case .low: return t(zh: "偏低", en: "Low", ko: "낮음", ja: "低め", ru: "Низкое")
        case .moderate: return t(zh: "正常", en: "Moderate", ko: "보통", ja: "普通", ru: "Среднее")
        case .high: return t(zh: "不错", en: "High", ko: "높음", ja: "高め", ru: "Высокое")
        }
    }
    func rhythmSuggestionTitle(_ minutes: Int) -> String {
        t(zh: "近期记录 · 试试 \(minutes) 分钟", en: "Recent sessions · try \(minutes) min", ko: "최근 기록 · \(minutes)분 도전", ja: "最近の記録 · \(minutes)分を試す", ru: "По записям · \(minutes) мин")
    }
    var rhythmSuggestionHint: String {
        t(zh: "参考近期相近时长的专注记录，仅调整下一轮，不改变原计划。", en: "Based on recent similar focus sessions. Changes only the next session, not your usual plan.", ko: "최근 비슷한 집중 기록을 참고합니다. 다음 세션만 조정하며 기존 계획은 유지합니다.", ja: "最近の同程度の集中記録に基づき、次の回だけ調整します。元の計画は変えません。", ru: "По недавним похожим сеансам. Меняет только следующий сеанс, не обычный план.")
    }
    var readinessApplySuggestion: String { t(zh: "按建议开始", en: "Start Suggested", ko: "추천 시작", ja: "提案で開始", ru: "По совету") }
    var readinessUseOriginal: String { t(zh: "按原计划", en: "Use Original", ko: "원래대로", ja: "元の計画", ru: "Как обычно") }
    var readinessAuto: String { t(zh: "自动", en: "Auto", ko: "자동", ja: "自動", ru: "Авто") }
    var readinessNoData: String { t(zh: "数据不足，按你平时节奏来", en: "Not enough data, use your usual pace", ko: "데이터 부족, 평소대로", ja: "データ不足、いつものペースで", ru: "Мало данных, обычный темп") }
    func healthReadinessReason(_ reasons: [FocusHealthReadinessReason]) -> String {
        // Translate the current structured reasons whenever the in-app
        // language changes; never trigger another HealthKit read for this.
        let phrases = reasons.map { reason -> String in
            switch reason {
            case .sleepBelow(let percent):
                return t(zh: "睡眠比平时少 \(percent)%", en: "Sleep was \(percent)% below usual", ko: "수면이 평소보다 \(percent)% 적음", ja: "睡眠が普段より \(percent)% 少ない", ru: "Сон на \(percent)% короче обычного")
            case .sleepNearUsual:
                return t(zh: "睡眠接近平时", en: "Sleep was close to usual", ko: "수면이 평소와 비슷함", ja: "睡眠は普段に近い", ru: "Сон близок к обычному")
            case .restingAbove(let bpm):
                return t(zh: "静息心率比平时高 \(bpm) bpm", en: "Resting heart rate \(bpm) bpm above usual", ko: "안정 시 심박수가 평소보다 \(bpm) bpm 높음", ja: "安静時心拍数が普段より \(bpm) bpm 高い", ru: "Пульс в покое на \(bpm) уд/мин выше обычного")
            case .variabilityBelow:
                return t(zh: "HRV 低于平时", en: "HRV below usual", ko: "HRV가 평소보다 낮음", ja: "HRVが普段より低い", ru: "HRV ниже обычного")
            case .activityAbove:
                return t(zh: "昨天活动量偏高", en: "Yesterday's activity was higher than usual", ko: "어제 활동량이 평소보다 많음", ja: "昨日の活動量が普段より多い", ru: "Вчера активность была выше обычной")
            case .nearBaseline:
                return t(zh: "数据接近你平时基线", en: "Readings are close to your usual baseline", ko: "데이터가 평소 기준선과 비슷함", ja: "普段の基準値に近い", ru: "Показатели близки к вашему обычному уровню")
            }
        }
        let separator = lang == .zhHans ? "，" : (lang == .ja ? "、" : ", ")
        return phrases.isEmpty ? readinessNoData : phrases.joined(separator: separator)
    }
    func readinessManualReason(_ level: ReadinessLevel) -> String {
        switch level {
        case .low: return t(zh: "你手动标记为偏低", en: "You marked low", ko: "낮음으로 표시", ja: "低めとマーク", ru: "Отмечено низкое")
        case .moderate: return t(zh: "你手动标记为正常", en: "You marked moderate", ko: "보통으로 표시", ja: "普通とマーク", ru: "Отмечено среднее")
        case .high: return t(zh: "你手动标记为不错", en: "You marked high", ko: "높음으로 표시", ja: "高めとマーク", ru: "Отмечено высокое")
        }
    }
    func readinessSuggestion(for level: ReadinessLevel) -> String {
        switch level {
        case .low: return t(zh: "先做 8 分钟，只完成第一小步", en: "Start with 8 min, just the first step", ko: "8분 먼저, 첫 단계만", ja: "まず8分、最初の一歩だけ", ru: "Сначала 8 мин, только первый шаг")
        case .moderate: return t(zh: "直接开始 25 分钟", en: "Start 25 min directly", ko: "바로 25분 시작", ja: "すぐ25分開始", ru: "Сразу 25 мин")
        case .high: return t(zh: "状态不错，45 分钟，中间别切窗口", en: "Good state, 45 min, don't switch windows", ko: "좋은 상태, 45분, 창 전환 금지", ja: "好調、45分、画面切替なし", ru: "Хорошо, 45 мин, не переключаться")
        }
    }
    var cognitiveLoadLabel: String { t(zh: "认知负荷", en: "Cognitive Load", ko: "인지 부하", ja: "認知負荷", ru: "Нагрузка") }
    func cognitiveLoadName(_ load: CognitiveLoad) -> String {
        switch load {
        case .high: return t(zh: "高", en: "High", ko: "높음", ja: "高", ru: "Высокая")
        case .medium: return t(zh: "中", en: "Medium", ko: "보통", ja: "中", ru: "Средняя")
        case .low: return t(zh: "低", en: "Low", ko: "낮음", ja: "低", ru: "Низкая")
        case .recovery: return t(zh: "恢复", en: "Recovery", ko: "회복", ja: "回復", ru: "Восстановление")
        }
    }
    var secondaryBackLabel: String { t(zh: "返回", en: "Back", ko: "뒤로", ja: "戻る", ru: "Назад") }
    var dueDatePrefix: String { t(zh: "截止", en: "Due", ko: "마감", ja: "期限", ru: "Срок") }
    var readinessActionLabel: String { t(zh: "查看状态分析", en: "View readiness", ko: "상태 분석 보기", ja: "状態分析を見る", ru: "Анализ состояния") }
    var statsDetailSectionTitle: String { t(zh: "详细记录", en: "Session Details", ko: "상세 기록", ja: "詳細記録", ru: "Подробные записи") }
    var statsEmptyDayRecords: String { t(zh: "当天暂无专注记录", en: "No focus sessions for this day", ko: "오늘 집중 기록이 없습니다", ja: "この日の集中記録はありません", ru: "За этот день записей нет") }
    var statsDayDetailHint: String { t(zh: "查看当天专注详细记录", en: "View detailed focus sessions for this day", ko: "오늘 집중 상세 기록 보기", ja: "この日の集中詳細を見る", ru: "Подробные записи за день") }
    var totalStatsTitle: String { t(zh: "累计专注", en: "Total Focus", ko: "누적 집중", ja: "累計集中", ru: "Всего") }
    var taskInsightsTitle: String { t(zh: "任务表现", en: "Task Performance", ko: "작업 성과", ja: "タスク実績", ru: "Результаты задач") }
    var taskInsightsEmpty: String { t(zh: "完成几次关联任务的专注后，这里会显示各项任务的投入时间。", en: "Focus on linked tasks a few times to see where your time goes.", ko: "작업을 연결해 몇 차례 집중하면 시간이 어떻게 사용되는지 표시됩니다.", ja: "タスクを関連付けて集中すると、投入時間が表示されます。", ru: "Свяжите задачи с несколькими сессиями, чтобы увидеть затраченное время.") }
    var unlinkedFocus: String { t(zh: "未关联任务", en: "Unassigned", ko: "연결되지 않은 작업", ja: "未関連タスク", ru: "Без задачи") }
    var unlinkSelectedTask: String { t(zh: "解除任务关联", en: "Clear selected task", ko: "선택 작업 연결 해제", ja: "選択タスクの関連付けを解除", ru: "Отвязать задачу") }
    func taskSessionCount(_ count: Int) -> String { t(zh: "\(count) 次专注", en: "\(count) sessions", ko: "\(count)회 집중", ja: "\(count) 回", ru: "Сессий: \(count)") }
    var todayStatsTitle: String { t(zh: "今日专注", en: "Today", ko: "오늘의 집중", ja: "今日の集中", ru: "Сегодня") }
    var statCountLabel: String { t(zh: "次数", en: "Sessions", ko: "횟수", ja: "回数", ru: "Сессии") }
    var statDurationLabel: String { t(zh: "时长", en: "Duration", ko: "시간", ja: "時間", ru: "Время") }
    var statDailyAvgLabel: String { t(zh: "日均时长", en: "Daily Avg", ko: "일 평균", ja: "1日平均", ru: "В день") }
    var statsDistributionTitle: String { t(zh: "专注时长分布", en: "Focus Distribution", ko: "집중 시간 분포", ja: "集中時間の分布", ru: "Распределение") }
    var statsDay: String { t(zh: "日", en: "Day", ko: "일", ja: "日", ru: "День") }
    var statsWeek: String { t(zh: "周", en: "Week", ko: "주", ja: "週", ru: "Нед") }
    var statsMonth: String { t(zh: "月", en: "Month", ko: "월", ja: "月", ru: "Мес") }
    var emptyRangeHint: String { t(zh: "当前时段暂无数据，点击计时开始专注吧", en: "No data for this period yet. Start a focus session!", ko: "이 기간의 기록이 없습니다. 집중을 시작해 보세요", ja: "この期間のデータはまだありません", ru: "Нет данных за период. Начните фокус!") }
    var statsHistoryTitle: String { t(zh: "专注记录", en: "Session Records", ko: "집중 기록", ja: "集中記録", ru: "История сессий") }
    var statsHourlyTitle: String { t(zh: "本月完成时段分布", en: "Monthly Focus by Finish Time", ko: "월간 완료 시간대별 집중", ja: "月間完了時間帯別の集中", ru: "По времени завершения за месяц") }
    var statsEmptyMonth: String { t(zh: "本月暂无时段数据", en: "No hourly data this month", ko: "이번 달 시간대 기록 없음", ja: "今月の時間帯データなし", ru: "Нет данных за месяц") }
    func statsHourLabel(_ hour: Int) -> String { t(zh: "\(hour)点", en: "\(hour)h", ko: "\(hour)시", ja: "\(hour)時", ru: "\(hour)ч") }
    var statsMinUnit: String { t(zh: "分钟", en: "min", ko: "분", ja: "分", ru: "мин") }
    func greetingTitle(hour: Int) -> String {
        switch hour {
        case 5..<12: return t(zh: "早上好，愿你今天从容开始", en: "Good morning", ko: "좋은 아침이에요", ja: "おはようございます", ru: "Доброе утро")
        case 12..<18: return t(zh: "下午好，保持温柔的节奏", en: "Good afternoon", ko: "좋은 오후예요", ja: "こんにちは", ru: "Добрый день")
        case 18..<23: return t(zh: "晚上好，辛苦了一整天", en: "Good evening", ko: "좋은 저녁이에요", ja: "こんばんは", ru: "Добрый вечер")
        default: return t(zh: "夜深了，记得留点时间休息", en: "Rest well tonight", ko: "늦은 밤이에요, 푹 쉬세요", ja: "遅い時間です、ゆっくり休んで", ru: "Поздний час, берегите себя")
        }
    }
    func greetingSubtitle(hour: Int) -> String {
        switch hour {
        case 5..<12: return t(zh: "先选一件最重要的事，慢慢进入状态就好。", en: "Pick one gentle priority and ease into focus.", ko: "가장 중요한 일 하나부터 천천히 시작해 보세요.", ja: "まずは大切なことを一つ、ゆっくり始めましょう。", ru: "Выберите одну задачу и спокойно начните.")
        case 12..<18: return t(zh: "如果有点累，喝口水、做个短专注也没关系。", en: "Hydrate and take a short, calm session if you'd like.", ko: "조금 지쳤다면 물 한 잔 마시고 짧게 집중해도 좋아요.", ja: "少し疲れたら水を飲んで、短い集中でも大丈夫。", ru: "Если устали, сделайте короткую сессию.")
        case 18..<23: return t(zh: "收尾今天的小目标，不用勉强自己冲刺。", en: "Wrap up what matters today—no need to rush.", ko: "오늘의 작은 목표를 차분히 마무리해 보세요.", ja: "今日の小さな目標を優しく締めくくりましょう。", ru: "Завершите главное на сегодня без спешки.")
        default: return t(zh: "专注随时可以明天继续，早点睡也是自律。", en: "Focus can wait for tomorrow—rest counts too.", ko: "집중은 내일 이어가도 돼요. 일찍 쉬는 것도 꾸준함이에요.", ja: "続きは明日でも大丈夫。休むことも大切です。", ru: "Продолжить можно завтра — отдых тоже важен.")
        }
    }
}

// MARK: - Device Layout

private struct DeviceLayoutProfile {
    let viewportWidth: CGFloat
    let horizontalMargin: CGFloat
    let timerControlMaxWidth: CGFloat
    let contentMaxWidth: CGFloat
    let dockMaxWidth: CGFloat
    let dialMinSize: CGFloat
    let dialMaxSize: CGFloat
    var visibleContentWidth: CGFloat { max(0, min(viewportWidth, contentMaxWidth) - 2 * horizontalMargin) }
    static func resolve(width: CGFloat, height: CGFloat, hSize: UserInterfaceSizeClass?) -> DeviceLayoutProfile {
        let grid = FocusVisualGrid.resolve(width: width, regular: hSize == .regular)
        if hSize == .regular && width >= 768 {
            return DeviceLayoutProfile(viewportWidth: width, horizontalMargin: grid.horizontalMargin, timerControlMaxWidth: 420, contentMaxWidth: grid.contentMaxWidth, dockMaxWidth: 460, dialMinSize: 250, dialMaxSize: 340)
        }
        if width >= 540 {
            return DeviceLayoutProfile(viewportWidth: width, horizontalMargin: grid.horizontalMargin, timerControlMaxWidth: 380, contentMaxWidth: grid.contentMaxWidth, dockMaxWidth: 420, dialMinSize: 210, dialMaxSize: min(300, max(210, height * 0.42)))
        }
        return DeviceLayoutProfile(viewportWidth: width, horizontalMargin: grid.horizontalMargin, timerControlMaxWidth: 360, contentMaxWidth: grid.contentMaxWidth, dockMaxWidth: 400, dialMinSize: 200, dialMaxSize: 316)
    }
}

// MARK: - Appearance & Models

enum GlassAppearance: String, CaseIterable, Identifiable {
    case liquidGlass, frosted
    var id: String { rawValue }
    static var supportsLiquidGlass: Bool {
        if #available(iOS 26.0, macOS 26.0, *) { return true } else { return false }
    }
    static var osDefault: GlassAppearance { supportsLiquidGlass ? .liquidGlass : .frosted }
    var usesLiquidGlass: Bool { Self.supportsLiquidGlass && self == .liquidGlass }
}

enum DockTab: Int, CaseIterable, Identifiable {
    case timer = 0, readiness = 2, tasks = 3, timeline = 4, settings = 5
    static let primaryTabs: [DockTab] = [.timer, .tasks, .timeline, .settings]
    var primaryDockTab: DockTab {
        switch self {
        case .readiness: return .timeline
        default: return self
        }
    }
    var id: Int { rawValue }
    var icon: String {
        switch self {
        case .timer: return "timer"
        case .readiness: return "heart.text.square"
        case .tasks: return "checklist"
        case .timeline: return "chart.pie"
        case .settings: return "gearshape"
        }
    }
    var selectedIcon: String {
        switch self {
        case .timer: return "timer"
        case .readiness: return "heart.text.square.fill"
        case .tasks: return "checklist"
        case .timeline: return "chart.pie.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

enum ClockMode: String, CaseIterable, Identifiable, Codable {
    case countdown, stopwatch
    var id: String { rawValue }
}

enum CognitiveLoad: String, Codable, CaseIterable, Identifiable {
    case high, medium, low, recovery
    var id: String { rawValue }
}

enum ReadinessLevel: String, Codable, CaseIterable {
    case low, moderate, high
}

struct ReadinessSignals: Codable, Equatable {
    var sleepRatio: Double?
    var rhrDelta: Double?
    var hrvRatio: Double?
    var yesterdayLoad: Double?
    // Raw HealthKit measurements are retained for the companion detail view.
    var sleepHours: Double? = nil
    var restingHeartRateBPM: Double? = nil
    var hrvMilliseconds: Double? = nil
    var yesterdayActiveEnergyKcal: Double? = nil

    // HealthKit intentionally does not reveal read-permission status to apps.
    // A non-nil sample is the only positive proof that this app can read data.
    var availableMetricCount: Int {
        [sleepHours, restingHeartRateBPM, hrvMilliseconds, yesterdayActiveEnergyKcal]
            .compactMap { $0 }
            .count
    }

    var hasReadableMetrics: Bool {
        availableMetricCount > 0
    }

    // A readiness estimate requires at least two independent comparisons to
    // the user's own baseline; a single metric must never drive a strong label.
    var hasEnoughForReadiness: Bool {
        [sleepRatio, rhrDelta, hrvRatio, yesterdayLoad].compactMap { $0 }.count >= 2
    }

    var reasonParts: [FocusHealthReadinessReason] {
        FocusHealthReadinessReasonPolicy.reasons(sleepRatio: sleepRatio, rhrDelta: rhrDelta,
            hrvRatio: hrvRatio, yesterdayLoad: yesterdayLoad)
    }
}

struct ReadinessSnapshot: Codable, Equatable {
    let level: ReadinessLevel
    let reason: String
    let recommendedFocusMinutes: Int
    let recommendedBreakMinutes: Int
    let suggestedStartAction: String
    let generatedAt: Date
    let source: String
}

struct SessionRecord: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var mode: ClockMode
    var durationSeconds: Int
    var colorHex: String
    var completedAt: Date
    var plannedSeconds: Int?
    var wasInterrupted: Bool?
    var stateRaw: String?
    var taskID: UUID?
    var taskTitleSnapshot: String?

    init(id: UUID = UUID(), title: String, mode: ClockMode, durationSeconds: Int, colorHex: String, completedAt: Date = Date(), plannedSeconds: Int? = nil, wasInterrupted: Bool? = nil, stateRaw: String? = nil, taskID: UUID? = nil, taskTitleSnapshot: String? = nil) {
        self.id = id; self.title = title; self.mode = mode
        self.durationSeconds = durationSeconds; self.colorHex = colorHex; self.completedAt = completedAt
        self.plannedSeconds = plannedSeconds; self.wasInterrupted = wasInterrupted; self.stateRaw = stateRaw; self.taskID = taskID; self.taskTitleSnapshot = taskTitleSnapshot
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        mode = try c.decode(ClockMode.self, forKey: .mode)
        durationSeconds = try c.decode(Int.self, forKey: .durationSeconds)
        colorHex = try c.decode(String.self, forKey: .colorHex)
        completedAt = try c.decode(Date.self, forKey: .completedAt)
        plannedSeconds = try c.decodeIfPresent(Int.self, forKey: .plannedSeconds)
        wasInterrupted = try c.decodeIfPresent(Bool.self, forKey: .wasInterrupted)
        stateRaw = try c.decodeIfPresent(String.self, forKey: .stateRaw)
        taskID = try c.decodeIfPresent(UUID.self, forKey: .taskID)
        taskTitleSnapshot = try c.decodeIfPresent(String.self, forKey: .taskTitleSnapshot)
    }
}

/// An in-memory export document, not an import/migration or internal file.
/// SwiftUI supplies the system Files destination only after a user's choice.
private struct FocusDataExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let bytes: Data

    init(bytes: Data) { self.bytes = bytes }

    init(configuration: ReadConfiguration) throws {
        // No import entry point or restoration is promised by this export.
        throw CocoaError(.fileReadUnknown)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

private struct FocusDataExportControl: View {
    let l10n: L10n
    let active: Bool
    let prepare: () throws -> FocusDataExportDocument
    @State private var document: FocusDataExportDocument?
    @State private var showingExporter = false
    @State private var outcome: Outcome?

    private enum Outcome { case unavailable, failed, saved }

    private var outcomeText: String? {
        switch outcome {
        case .unavailable: return l10n.dataExportUnavailable
        case .failed: return l10n.dataExportFailed
        case .saved: return l10n.dataExportSaved
        case nil: return nil
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(l10n.dataExportScope)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                guard active, document == nil, !showingExporter else { return }
                outcome = nil
                do {
                    document = try prepare()
                    showingExporter = true
                } catch {
                    document = nil
                    outcome = .unavailable
                }
            } label: {
                Label(l10n.dataExportTitle, systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!active || showingExporter || document != nil)
            .accessibilityIdentifier("settings.data.export.records-tasks")
            .accessibilityHint(l10n.dataExportScope)
            if let outcomeText {
                Text(outcomeText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        // This API explicitly supports cancellation from iOS/iPadOS 17.
        // The app only supplies memory; it never stages a private export
        // file itself, guesses a destination or sends it to an AI service.
        .fileExporter(isPresented: $showingExporter, document: document,
                      contentTypes: [.json], defaultFilename: "Zhixu-Focus-Tasks") { result in
            document = nil
            switch result {
            case .success: outcome = .saved
            case .failure: outcome = .failed
            }
        } onCancellation: {
            document = nil
            outcome = nil
        }
    }
}

/// A conservative, entirely local suggestion, independent of HealthKit and AI.
/// Only explicit comparable countdown history can trigger it; the user can
/// keep the original plan by doing nothing.
enum FocusRhythmSuggestion {
    static func shorterMinutes(records: [SessionRecord], plannedSeconds: Int,
                               taskID: UUID?, now: Date = Date()) -> Int? {
        let plan = plannedSeconds / 60
        guard plan >= 15 else { return nil }
        let cutoff = now.addingTimeInterval(-7 * 24 * 60 * 60)
        let comparable = records.filter { record in
            guard record.mode == .countdown, record.completedAt >= cutoff,
                  record.completedAt <= now, let previousPlan = record.plannedSeconds,
                  previousPlan >= 15 * 60, record.wasInterrupted != nil,
                  // Ignore accidental starts, zero-length and corrupt data.
                  record.durationSeconds >= 60, record.durationSeconds <= previousPlan,
                  abs(Double(previousPlan) - Double(plannedSeconds)) <= 5 * 60
            else { return false }
            return true
        }.sorted { $0.completedAt > $1.completedAt }

        // A selected task gets its own evidence; do not infer a problem with
        // that task from other tasks. General focus can use a general pattern.
        let matching = taskID.map { id in comparable.filter { $0.taskID == id } } ?? comparable
        let recent = Array(matching.prefix(8))
        guard recent.count >= 4 else { return nil }
        let stoppedEarly = recent.filter {
            $0.wasInterrupted == true && $0.durationSeconds <= ($0.plannedSeconds ?? 0) - 120
        }
        guard stoppedEarly.count >= 2, stoppedEarly.count * 2 >= recent.count else { return nil }
        let durations = stoppedEarly.map(\.durationSeconds).sorted()
        let median = durations[(durations.count - 1) / 2]
        let rounded = max(5, (median / 300) * 5)
        return min(15, min(plan - 5, rounded))
    }
}

struct ColorSwatchOption: Identifiable {
    let id: String
    let name: String
    let hex: String
    static let backgrounds: [ColorSwatchOption] = [
        ColorSwatchOption(id: "auto", name: "自动", hex: ""),
        ColorSwatchOption(id: "ocean", name: "海蓝", hex: "#0E2B52"),
        ColorSwatchOption(id: "mist", name: "雾蓝", hex: "#EAF2FF"),
        ColorSwatchOption(id: "mint", name: "薄荷", hex: "#E6F5F0"),
        ColorSwatchOption(id: "iris", name: "鸢尾", hex: "#EFEAFF"),
        ColorSwatchOption(id: "peach", name: "暖桃", hex: "#FFF1E6")
    ]
    static let themes: [ColorSwatchOption] = [
        ColorSwatchOption(id: "blue", name: "湛蓝", hex: "#0A84FF"),
        ColorSwatchOption(id: "teal", name: "青碧", hex: "#30B0C7"),
        ColorSwatchOption(id: "green", name: "森绿", hex: "#34C759"),
        ColorSwatchOption(id: "purple", name: "星紫", hex: "#AF52DE"),
        ColorSwatchOption(id: "orange", name: "琥珀", hex: "#FF9500"),
        ColorSwatchOption(id: "rose", name: "绯红", hex: "#FF375F")
    ]
}

private let maxSavedBgImages: Int = FocusBackgroundPhotoBudget.maximumThumbnailCount
private let fallbackAccentHex: String = "#0A84FF"

// MARK: - Background Storage

struct SavedBgImageItem: Identifiable, Codable, Equatable {
    let id: String
    var filename: String
}

private enum BackgroundGalleryStore {
    static var docsURL: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static func fileURL(for filename: String) -> URL? {
        FocusBackgroundFileStorage.ownedImageURL(filename: filename, directory: docsURL)
    }
#if canImport(UIKit)
    /// Only the already encoded, pixel-bounded derivative reaches permanent
    /// storage. Never write or mutate an older user-selected background.
    static func saveJPEG(_ data: Data) -> SavedBgImageItem? {
        guard !data.isEmpty, data.count <= FocusBackgroundPhotoBudget.maximumEncodedBytes else { return nil }
        let id = UUID().uuidString
        let filename = "zilvzhong_bg_\(id).jpg"
        guard let url = fileURL(for: filename) else { return nil }
        do {
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return SavedBgImageItem(id: id, filename: filename)
        } catch { return nil }
    }

    static func delete(_ filename: String) -> Bool {
        FocusBackgroundFileStorage.removeOwnedImage(filename: filename, directory: docsURL)
    }
#endif
}

#if canImport(UIKit)
private struct ActiveBackgroundPhoto {
    let id: String
    let image: UIImage
    let isDark: Bool
}

#endif

// MARK: - Color Utils

extension Color {
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return nil }
        self.init(red: Double((value >> 16) & 0xFF) / 255.0, green: Double((value >> 8) & 0xFF) / 255.0, blue: Double(value & 0xFF) / 255.0)
    }
    func toHex() -> String? {
#if canImport(UIKit)
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) {
            return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
        }
        return nil
#else
        return nil
#endif
    }
    static func isDarkHex(_ hex: String) -> Bool {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return false }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        func linear(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return (0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)) < 0.50
    }
}

// MARK: - Surface Helpers (Liquid Glass Preserved)

extension View {
    @ViewBuilder
    func adaptiveCapsuleSurface(useLiquidGlass: Bool, colorScheme: ColorScheme = .dark, tint: Color? = nil, interactive: Bool = false) -> some View {
        if useLiquidGlass {
            if #available(iOS 26.0, macOS 26.0, *) {
                let glass: Glass = {
                    var g: Glass = .regular
                    if let tint { g = g.tint(tint) }
                    return interactive ? g.interactive() : g
                }()
                self
                    .background {
                        if let tint {
                            Capsule().fill(tint.opacity(0.16))
                        }
                    }
                    .glassEffect(glass, in: Capsule())
            } else { self.frostedCapsuleFallback(tint: tint, colorScheme: colorScheme) }
        } else { self.frostedCapsuleFallback(tint: tint, colorScheme: colorScheme) }
    }
    private func frostedCapsuleFallback(tint: Color?, colorScheme: ColorScheme) -> some View {
        self.background {
            if let tint {
                Capsule().fill(tint.opacity(0.92)).overlay(Capsule().strokeBorder(Color.white.opacity(0.20), lineWidth: 0.65))
            } else {
                Capsule().fill(.ultraThinMaterial)
                    .overlay(Capsule().fill((colorScheme == .dark ? Color.black : Color.white).opacity(0.32)))
                    .overlay(Capsule().strokeBorder(Color.primary.opacity(0.16), lineWidth: 0.75))
            }
        }
    }
    @ViewBuilder
    func adaptiveGlassContainer(useLiquidGlass: Bool, spacing: CGFloat = 12) -> some View {
        if useLiquidGlass {
            if #available(iOS 26.0, macOS 26.0, *) { GlassEffectContainer(spacing: spacing) { self } }
            else { self }
        } else { self }
    }
    @ViewBuilder
    func adaptiveGlassID<ID: Hashable & Sendable>(_ id: ID, in namespace: Namespace.ID, useLiquidGlass: Bool) -> some View {
        if useLiquidGlass {
            if #available(iOS 26.0, macOS 26.0, *) { self.glassEffectID(id, in: namespace) }
            else { self }
        } else { self }
    }
    // Alignment belongs to the enclosing frame. A local icon must not
    // inherit the sheet's changing corner radii during presentation.
    @ViewBuilder
    func circularIconSurface(useLiquidGlass: Bool, colorScheme: ColorScheme, interactive: Bool = false) -> some View {
        if useLiquidGlass, #available(iOS 26.0, macOS 26.0, *) {
            self.glassEffect(interactive ? Glass.regular.interactive() : Glass.regular, in: Circle())
                .clipShape(Circle())
        } else {
            self.frostedRoundedFallback(shape: Circle(), tint: nil, colorScheme: colorScheme)
                .clipShape(Circle())
        }
    }

    @ViewBuilder
    func adaptiveRoundedSurface(useLiquidGlass: Bool, colorScheme: ColorScheme = .dark, cornerRadius: CGFloat = AppRadius.card, tint: Color? = nil, tintOpacity: Double = 0.16, interactive: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if useLiquidGlass {
            if #available(iOS 26.0, macOS 26.0, *) {
                let glass: Glass = {
                    var g: Glass = .regular
                    if let tint { g = g.tint(tint) }
                    return interactive ? g.interactive() : g
                }()
                self
                    .background {
                        if let tint {
                            shape.fill(tint.opacity(tintOpacity))
                        }
                    }
                    .glassEffect(glass, in: shape)
            } else { self.frostedRoundedFallback(shape: shape, tint: tint, colorScheme: colorScheme) }
        } else { self.frostedRoundedFallback(shape: shape, tint: tint, colorScheme: colorScheme) }
    }
    private func frostedRoundedFallback<S: InsettableShape>(shape: S, tint: Color?, colorScheme: ColorScheme) -> some View {
        self.background {
            if let tint {
                shape.fill(tint.opacity(0.92)).overlay(shape.strokeBorder(Color.white.opacity(0.20), lineWidth: 0.65))
            } else {
                shape.fill(.ultraThinMaterial)
                    .overlay(shape.fill((colorScheme == .dark ? Color.black : Color.white).opacity(0.32)))
                    .overlay(shape.strokeBorder(Color.primary.opacity(0.16), lineWidth: 0.75))
            }
        }
    }
}

/// Data and settings are the content layer; navigation and floating actions
/// own the more expressive Liquid Glass material. Keep content calm while
/// preserving contrast over user-selected wallpapers.
private struct FocusContentSurface: ViewModifier {
    let scheme: ColorScheme
    let cornerRadius: CGFloat
    let tint: Color?
    let stableCompositing: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content.background {
            ZStack {
                if reduceTransparency || stableCompositing {
                    shape.fill(scheme == .dark ? Color(white: 0.15) : Color(white: 0.96))
                } else {
                    shape.fill(.regularMaterial)
                    // A subtle tonal separation, rather than decorative chrome.
                    shape.fill(Color.primary.opacity(scheme == .dark ? 0.060 : 0.035))
                }
                if let tint {
                    shape.fill(tint.opacity(scheme == .dark ? 0.13 : 0.09))
                }
                if contrast == .increased {
                    shape.strokeBorder(Color.primary.opacity(0.35), lineWidth: 1)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

extension View {
    func focusContentSurface(colorScheme: ColorScheme, cornerRadius: CGFloat = AppRadius.card,
                             tint: Color? = nil, stableCompositing: Bool = false) -> some View {
        modifier(FocusContentSurface(scheme: colorScheme, cornerRadius: cornerRadius,
                                     tint: tint, stableCompositing: stableCompositing))
    }
}

struct SpringCapsuleStyle<S: InsettableShape>: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let shape: S
    let pressedScale: CGFloat
    init(shape: S = Capsule(), pressedScale: CGFloat = 0.96) { self.shape = shape; self.pressedScale = pressedScale }
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(shape)
            .scaleEffect(configuration.isPressed && !reduceMotion ? pressedScale : 1.0)
            .animation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.74), value: configuration.isPressed)
    }
}

// MARK: - Formatting

private func formatClock(_ totalSeconds: Int) -> String {
    let clamped = max(0, totalSeconds)
    let h = clamped / 3600, m = (clamped % 3600) / 60, s = clamped % 60
    if h > 0 { return String(format: "%02d:%02d:%02d", h, m, s) }
    return String(format: "%02d:%02d", m, s)
}

// MARK: - StandBy Clock (Directional numericText restored)

private struct StandByClockDigits: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let text: String
    let countsDown: Bool
    let isDraggingWheel: Bool
    var compact = false
    var body: some View {
        Text(text)
            .font(.system(size: text.count > 5 ? 44 : 60, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.primary)
            .contentTransition(.numericText(countsDown: countsDown))
            .animation(reduceMotion ? nil : (isDraggingWheel ? .spring(response: 0.26, dampingFraction: 0.86) : .spring(response: 0.48, dampingFraction: 0.82)), value: text)
            .lineLimit(1).minimumScaleFactor(compact ? 0.42 : 0.68).allowsTightening(true)
    }
}

// MARK: - Notification cards

private struct OpenNotificationKey: EnvironmentKey {
    static let defaultValue: Binding<String?> = .constant(nil)
}

private extension EnvironmentValues {
    var openNotification: Binding<String?> {
        get { self[OpenNotificationKey.self] }
        set { self[OpenNotificationKey.self] = newValue }
    }
}

private struct NotificationList: ViewModifier {
    @State private var active: String?
    func body(content: Content) -> some View {
        let list = content.environment(\.openNotification, $active)
        if #available(iOS 18.0, *) {
            list.onScrollPhaseChange { _, phase in
                if phase == .interacting { active = nil }
            }
        } else {
            list
        }
    }
}

extension View {
    func focusCardList(maxWidth: CGFloat) -> some View {
        // The viewport is edge to edge. Inset grouped cells clip the moving
        // card at the margin, leaving a vertical cut inside the screen.
        self.listStyle(.plain)
            .listSectionSpacing(0)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.hidden)
            .environment(\.defaultMinListRowHeight, 0)
            .modifier(NotificationList())
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }

    func focusListCell() -> some View { modifier(FocusAlignedListCell()) }
}

/// Only the real row margin changes with the shared grid. The native list,
/// swipe gesture ownership and separate glass contours remain unchanged.
private struct FocusAlignedListCell: ViewModifier {
    @Environment(\.focusChromeMargins) private var margins
    func body(content: Content) -> some View {
        content.padding(.horizontal, margins.horizontal)
            .padding(.vertical, 5)
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listSectionSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}

@available(iOS 18.0, *)
private struct NotificationPan: UIGestureRecognizerRepresentable {
    let move: (CGFloat) -> Void
    let finish: (CGFloat, Bool) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return false }
            let v = pan.velocity(in: nil)
            return abs(v.x) > abs(v.y) * 1.24
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        case .began, .changed:
            move(-pan.translation(in: nil).x)
        case .ended:
            move(-pan.translation(in: nil).x)
            finish(-pan.velocity(in: nil).x, false)
        case .cancelled, .failed:
            finish(0, true)
        default: break
        }
    }
}

struct NativeSwipeRow<RowContent: View>: View {
    let rowKey: String
    let rowAccessibilityLabel: String
    let privacyAccessibilityLabel: String
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let l10n: L10n
    let onTapCard: (() -> Void)?
    let onComplete: (() -> Void)?
    let onEdit: (() -> Void)?
    let completeTitle: String
    let onConfirmDelete: () -> Bool
    @ViewBuilder let content: () -> RowContent

    @State private var confirming = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.redactionReasons) private var redactionReasons

    private var resolvedRowAccessibilityLabel: String {
        redactionReasons.contains(.privacy) ? privacyAccessibilityLabel : rowAccessibilityLabel
    }

    @Environment(\.openNotification) private var openRow
    @State private var size = CGSize.zero
    @State private var distance: CGFloat = 0
    @State private var startDistance: CGFloat?
    @State private var settling: LiquidSwipeMotion?
    @State private var committing = false
    @State private var deletionToken: UUID?

    private var requestedActionCount: Int { 1 + (onEdit == nil ? 0 : 1) + (onComplete == nil ? 0 : 1) }
    private var layout: NotificationTravel {
        NotificationTravel(width: max(1, size.width), height: max(64, size.height),
                           count: NotificationTravel.resolvedCount(width: size.width, requested: requestedActionCount))
    }
    private var usesCompactActions: Bool { layout.count < requestedActionCount }

    private func currentReveal() -> CGFloat {
        settling?.value(at: CACurrentMediaTime()) ?? distance
    }

    private func settle(_ target: CGFloat, velocity: CGFloat = 0) {
        let from = currentReveal()
        startDistance = nil
        distance = target
        if reduceMotion || abs(from - target) < 0.5 {
            settling = nil
        } else {
            settling = LiquidSwipeMotion(from: from, to: target, start: CACurrentMediaTime(),
                                         duration: 0.43, initialVelocity: velocity, upperBound: layout.limit)
        }
    }

    private func close() { close(velocity: 0) }

    private func close(velocity: CGFloat) {
        guard !committing else { return }
        confirming = false
        if openRow.wrappedValue == rowKey { openRow.wrappedValue = nil }
        settle(0, velocity: velocity)
    }

    private func reset() {
        if openRow.wrappedValue == rowKey { openRow.wrappedValue = nil }
        confirming = false
        settling = nil
        distance = 0
        startDistance = nil
    }

    private func move(_ dx: CGFloat) {
        guard !committing, size.width > 0 else { return }
        let origin = startDistance ?? layout.rawDistance(for: currentReveal())
        if startDistance == nil {
            startDistance = origin
            settling = nil
            confirming = false
            openRow.wrappedValue = rowKey
        }
        // Discard excess displacement at the stop; the first point back
        // must move the card even after a long over-pull.
        let raw = origin + dx
        if raw > layout.limit { startDistance = layout.limit - dx }
        distance = layout.drag(raw)
    }

    private func finish(_ velocity: CGFloat, cancelled: Bool) {
        guard startDistance != nil, !committing else { return }
        if cancelled || openRow.wrappedValue != rowKey { close(); return }
        if distance >= layout.threshold && velocity > -240 {
            // A long pull exposes the confirmation. It never mutates data.
            confirming = true
            settle(layout.confirm, velocity: velocity)
        } else if distance > 10 && distance + velocity * 0.12 > layout.step * 0.47 {
            settle(layout.open, velocity: velocity)
        } else {
            close(velocity: velocity)
        }
    }

    private func requestDelete() {
        guard !committing, startDistance == nil else { return }
        if !confirming {
            openRow.wrappedValue = rowKey
            confirming = true
            settle(layout.confirm)
            return
        }
        guard openRow.wrappedValue == rowKey, abs(currentReveal() - layout.confirm) < 2 else { return }
        committing = true
        let token = UUID()
        deletionToken = token
        // Carry the entire glass surface off the leading edge, then let
        // List close the gap. A validated tap must survive row recycling.
        withAnimation(reduceMotion ? nil : .easeIn(duration: 0.17)) {
            leaving = true
        } completion: {
            guard deletionToken == token else { return }
            deletionToken = nil
            if openRow.wrappedValue == rowKey { openRow.wrappedValue = nil }
            var committed = false
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.28)) { committed = onConfirmDelete() }
            if !committed {
                // Persistence refused the proposed deletion. Bring the same
                // card back, fully visible and hittable, without a duplicate.
                committing = false
                withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.84)) {
                    leaving = false
                    reset()
                }
            }
        }
    }

    @State private var leaving = false

    // Glass is applied after each label has its real size. Do not clip
    // individual materials: the container owns the entire joining contour.
    @Namespace private var notificationGlassNamespace

    private var rowShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: layout.corner, style: .continuous)
    }

    @ViewBuilder
    private func control(_ slot: NotificationTravel.Slot, icon: String, title: String,
                         identifier: String, destructive: Bool = false, overflowMenu: Bool = false,
                         action: @escaping () -> Void) -> some View {
        let wide = destructive && confirming && slot.width >= min(176, layout.width)
        let enabled = slot.symbol > 0.99 && startDistance == nil && !committing &&
            openRow.wrappedValue == rowKey && (!confirming || destructive) &&
            abs(currentReveal() - (confirming ? layout.confirm : layout.open)) < 2
        if slot.exposed {
            HStack(spacing: 0) {
                if overflowMenu {
                    Menu {
                        if let onComplete {
                            Button { close(); onComplete() } label: { Label(completeTitle, systemImage: "checkmark") }
                        }
                        if let onEdit {
                            Button { close(); onEdit() } label: { Label(l10n.taskEditAction, systemImage: "pencil") }
                        }
                    } label: {
                        Image(systemName: icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(.primary)
                            .opacity(slot.symbol)
                            .frame(maxWidth: .infinity, minHeight: layout.height, maxHeight: layout.height)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(title)
                    .accessibilityIdentifier("swipe.\(identifier).\(rowKey)")
                } else {
                Button(action: action) {
                    HStack(spacing: 6) {
                        Image(systemName: icon)
                            .font(.system(size: 19, weight: .semibold))
                        if wide {
                            Text(l10n.confirmDelete)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .transition(.opacity)
                        }
                    }
                    .foregroundStyle(destructive ? Color(red: 1, green: 0.12, blue: 0.19) : Color.primary)
                    .opacity(slot.symbol)
                    .frame(maxWidth: .infinity, minHeight: layout.height, maxHeight: layout.height)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel(destructive && confirming ? l10n.confirmDelete : title)
                .accessibilityAction(.escape) { close() }
                .accessibilityIdentifier("swipe.\(identifier).\(rowKey)")
                }
            }
            .buttonStyle(SpringCapsuleStyle(shape: rowShape, pressedScale: reduceMotion ? 1 : 0.97))
            .frame(width: slot.width, height: layout.height)
            .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme,
                                    cornerRadius: layout.corner, interactive: true)
            .adaptiveGlassID(destructive ? "notification-delete" : "notification-\(identifier)",
                             in: notificationGlassNamespace, useLiquidGlass: useLiquidGlass)
            .contentShape(rowShape)
            .offset(x: -slot.trailing)
            .transition(.identity)
            .accessibilityHidden(!enabled)
            .allowsHitTesting(enabled)
        }
    }

    private func tapCard() {
        guard !committing, startDistance == nil, settling == nil else { return }
        if openRow.wrappedValue != nil || currentReveal() > 0.5 {
            openRow.wrappedValue = nil
            close()
        } else {
            onTapCard?()
        }
    }

    private func notification(at x: CGFloat) -> some View {
        ZStack(alignment: .trailing) {
            // Stable per-action glass identities. Only fully covered controls
            // leave the tree, so they cannot distort the closed card.
            if usesCompactActions {
                control(layout.slot(1, at: x), icon: "ellipsis", title: l10n.swipeOtherActions,
                        identifier: "more", overflowMenu: true) {}
            } else {
                if let onComplete {
                    control(layout.slot(layout.count - 1, at: x), icon: "checkmark",
                            title: completeTitle, identifier: "complete") {
                        close()
                        onComplete()
                    }
                }
                if let onEdit {
                    control(layout.slot(1, at: x), icon: "pencil",
                            title: l10n.taskEditAction, identifier: "edit") {
                        close()
                        onEdit()
                    }
                }
            }
            control(layout.slot(0, at: x), icon: "trash.fill", title: l10n.swipeClear,
                    identifier: confirming ? "confirm" : "delete", destructive: true,
                    action: requestDelete)

            Button(action: tapCard) {
                content()
                    .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme,
                                            cornerRadius: layout.corner, interactive: true)
                    .adaptiveGlassID("notification-card", in: notificationGlassNamespace, useLiquidGlass: useLiquidGlass)
                    .contentShape(rowShape)
            }
            .buttonStyle(.plain)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { newSize in
                if size != .zero && size != newSize && !committing { reset() }
                size = newSize
            }
            .accessibilityLabel(resolvedRowAccessibilityLabel)
            .accessibilityIdentifier("swipe.card.\(rowKey)")
            .accessibilityHidden(confirming && x >= layout.width)
            .accessibilityActions {
                if let onComplete { Button(completeTitle) { close(); onComplete() } }
                if let onEdit { Button(l10n.taskEditAction) { close(); onEdit() } }
                Button(confirming ? l10n.confirmDelete : l10n.swipeClear, action: requestDelete)
                if x > 0 { Button(l10n.cancel, action: close) }
            }
            .offset(x: -x)
        }
        .adaptiveGlassContainer(useLiquidGlass: useLiquidGlass, spacing: layout.gap)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .offset(x: leaving ? -layout.width - 32 : 0)
        .opacity(leaving ? 0 : 1)
    }

    @available(iOS 18.0, *)
    private var trackingRow: some View {
        TimelineView(.animation(paused: settling == nil)) { _ in
            notification(at: currentReveal())
        }
        .gesture(NotificationPan(move: move, finish: finish))
        .task(id: settling?.start) {
            guard let motion = settling else { return }
            try? await Task.sleep(for: .seconds(motion.duration))
            if !Task.isCancelled && settling?.start == motion.start { settling = nil }
        }
        .onChange(of: openRow.wrappedValue) { _, key in
            if key != rowKey && (distance != 0 || confirming || startDistance != nil) { close() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { reset() }
        }
        .onChange(of: rowKey) { _, _ in reset() }
        .onDisappear { reset() }
        .focusListCell()
    }

    @ViewBuilder var body: some View {
        if #available(iOS 18.0, *) {
            trackingRow
        } else {
            standardListRow
        }
    }

    // iOS 17 predates the native SwiftUI gesture recognizer bridge.
    private var card: some View {
        content()
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme,
                                    cornerRadius: 22)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var standardListRow: some View {
        HStack(spacing: 0) {
            if let onTapCard {
                Button(action: onTapCard) { card }
                    .buttonStyle(.plain)
            } else {
                card
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(resolvedRowAccessibilityLabel)
        .accessibilityIdentifier("swipe.card.\(rowKey)")
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // The first button is closest to the trailing edge. Only the
            // confirmation below is destructive, so cancelling never removes
            // or reinserts a cell, even transiently.
            Button {
                confirming = true
            } label: {
                Label(l10n.swipeClear, systemImage: "trash.fill")
            }
            .tint(Color(red: 1, green: 0.12, blue: 0.19))
            .accessibilityIdentifier("swipe.delete.\(rowKey)")

            if let onEdit {
                Button(action: onEdit) {
                    Label(l10n.taskEditAction, systemImage: "pencil")
                }
                .tint(.gray)
                .accessibilityIdentifier("swipe.edit.\(rowKey)")
            }
            if let onComplete {
                Button(action: onComplete) {
                    Label(completeTitle, systemImage: "checkmark")
                }
                .tint(.green)
                .accessibilityIdentifier("swipe.complete.\(rowKey)")
            }
        }
        .confirmationDialog(Text(resolvedRowAccessibilityLabel), isPresented: $confirming, titleVisibility: .visible) {
            Button(role: .destructive) {
                withAnimation(reduceMotion ? nil : .default) { _ = onConfirmDelete() }
            } label: {
                Text(l10n.confirmDelete)
            }
            .accessibilityIdentifier("swipe.confirm.\(rowKey)")
            Button(role: .cancel) { confirming = false } label: { Text(l10n.cancel) }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { confirming = false }
        }
        .onChange(of: rowKey) { _, _ in confirming = false }
        .focusListCell()
    }
}

// MARK: - Color Swatch Row

private struct ColorSwatchCapsuleRow: View {
    let swatches: [ColorSwatchOption]
    @Binding var selectedHex: String
    @Binding var customPickerColor: Color
    let accentColor: Color
    let effectiveColorScheme: ColorScheme
    let l10n: L10n
    var isSuppressed: Bool = false
    var onSelectPreset: (() -> Void)? = nil
    @State private var selectionTrigger: Int = 0
    private var isCustomSelected: Bool { !isSuppressed && !swatches.contains { $0.hex.uppercased() == selectedHex.uppercased() } }
    private var selectionTint: Color { Color(hex: selectedHex) ?? accentColor }
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(swatches) { swatch in
                    let selected = !isSuppressed && selectedHex.uppercased() == swatch.hex.uppercased()
                    Button {
                        selectedHex = swatch.hex
                        if let c = Color(hex: swatch.hex) { customPickerColor = c }
                        onSelectPreset?(); selectionTrigger += 1
                    } label: {
                        swatchCapsuleLabel(
                            title: l10n.swatchName(swatch.id, fallback: swatch.name),
                            dotColor: swatch.hex.isEmpty ? (effectiveColorScheme == .dark ? Color.black : Color.white) : (Color(hex: swatch.hex) ?? .white),
                            selected: selected
                        ).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(SpringCapsuleStyle())
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
                ZStack {
                    swatchCapsuleLabel(
                        title: l10n.customColor,
                        dotColor: isCustomSelected ? (Color(hex: selectedHex) ?? customPickerColor) : customPickerColor,
                        selected: isCustomSelected
                    )
                    .accessibilityHidden(true)
                    ColorPicker(l10n.customColor, selection: $customPickerColor, supportsOpacity: false)
                        .labelsHidden().colorMultiply(.clear)
                        .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                        .contentShape(Rectangle())
                        .accessibilityLabel(l10n.customColor)
                        .accessibilityAddTraits(isCustomSelected ? .isSelected : [])
                        .onChange(of: customPickerColor) { _, newColor in
                            if let hex = newColor.toHex() { selectedHex = hex; onSelectPreset?(); selectionTrigger += 1 }
                        }
                }
                .fixedSize().frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .padding(.horizontal, 16)
        }
        .compatHapticSelection(selectionTrigger)
    }
    private func swatchCapsuleLabel(title: String, dotColor: Color, selected: Bool) -> some View {
        HStack(spacing: 6) {
            Circle().fill(dotColor).frame(width: 16, height: 16)
                .overlay(Circle().strokeBorder(Color.primary.opacity(0.24), lineWidth: 0.75))
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.primary).lineLimit(1).fixedSize()
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Capsule().fill(selected ? selectionTint.opacity(0.22) : Color.primary.opacity(effectiveColorScheme == .dark ? 0.14 : 0.08)))
        .overlay(Capsule().strokeBorder(selected ? selectionTint : Color.primary.opacity(0.16), lineWidth: selected ? 1.5 : 0.75))
    }
}

// MARK: - Mori appearance (local, independent of theme)

private struct MoriAppearanceSettingsCard: View {
    @Binding var selectedHex: String
    let l10n: L10n
    let accentColor: Color
    let colorScheme: ColorScheme
    let isActive: Bool
    let availableWidth: CGFloat
    @Environment(\.dynamicTypeSize) private var textSize

    private struct Swatch: Identifiable {
        let id: String
        let hex: String
    }
    private let palette = [
        Swatch(id: "pearl", hex: ""),
        Swatch(id: "mist", hex: "#86B4E5"),
        Swatch(id: "mint", hex: "#69B7A7"),
        Swatch(id: "iris", hex: "#AA98D9"),
        Swatch(id: "rose", hex: "#D88FA5"),
        Swatch(id: "peach", hex: "#DFA86C"),
        Swatch(id: "slate", hex: "#747E92")
    ]
    @State private var selectionTrigger = 0
    private var appearance: MoriAppearance { MoriAppearance(storedHex: selectedHex) }

    private func color(for value: MoriAppearance) -> Color {
        Color(red: Double(value.red), green: Double(value.green), blue: Double(value.blue))
    }

    private var pickerColor: Binding<Color> {
        Binding(get: { color(for: appearance) }, set: { newColor in
#if canImport(UIKit)
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            guard UIColor(newColor).getRed(&red, green: &green, blue: &blue, alpha: &alpha),
                  let hex = MoriAppearance.hex(red: Double(red), green: Double(green), blue: Double(blue)) else { return }
            selectedHex = hex
#endif
        })
    }

    private func title(for swatch: Swatch) -> String {
        switch swatch.id {
        case "pearl": return l10n.moriPearlColor
        case "slate": return l10n.moriSlateColor
        default: return l10n.swatchName(swatch.id, fallback: swatch.id)
        }
    }

    var body: some View {
        let innerWidth = max(0, availableWidth - 32)
        let compact = FocusCompactGeometry.compactControls(width: innerWidth,
            accessibilityText: textSize.isAccessibilitySize, minimum: 210)
        let headingLayout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
        let previewLayout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 16))
        let previewSize = min(84, innerWidth)
        return VStack(alignment: .leading, spacing: 5) {
            headingLayout {
                Text(l10n.moriColorSection).font(.subheadline.weight(.semibold))
                if !compact { Spacer() }
                Button(l10n.moriRestorePearl) {
                    selectedHex = ""
                    selectionTrigger += 1
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                .frame(minWidth: 44, minHeight: 44)
                .disabled(!appearance.isCustom)
                .opacity(appearance.isCustom ? 1 : 0.45)
                .accessibilityIdentifier("mori.appearance.reset")
            }
            .padding(.horizontal, 16)

            previewLayout {
                // The preview is the same actual Metal renderer, not a
                // painted color circle or a separate avatar implementation.
                MoriParticleView(action: .quietIdle, chatPhase: .idle, energyBand: .balanced,
                                 motionIntensity: 0.30, isActive: isActive, isFocusActive: false,
                                 prefersReducedCadence: true, appearance: appearance)
                    .frame(width: previewSize, height: previewSize)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                ColorPicker(l10n.customColor, selection: pickerColor, supportsOpacity: false)
                    .font(.subheadline)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityIdentifier("mori.appearance.color-picker")
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(palette) { swatch in
                        let pigment = MoriAppearance(storedHex: swatch.hex)
                        let selected = appearance.storedHex == pigment.storedHex
                        let swatchColor = color(for: pigment)
                        Button {
                            selectedHex = pigment.storedHex
                            selectionTrigger += 1
                        } label: {
                            ZStack {
                                Circle().fill(swatchColor)
                                    .overlay {
                                        Circle().strokeBorder(selected
                                            ? focusIndicatorInk(for: accentColor, colorScheme: colorScheme, increased: false)
                                            : Color.primary.opacity(0.20),
                                            lineWidth: selected ? 2 : 0.75)
                                    }
                                if selected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(focusContrastForeground(for: swatchColor, colorScheme: colorScheme))
                                }
                            }
                            .frame(width: 31, height: 31)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(SpringCapsuleStyle(shape: Circle()))
                        .accessibilityLabel(title(for: swatch))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("mori.appearance.swatch." + swatch.id)
                    }
                }
                .padding(.horizontal, 12)
            }
        }
        .padding(.vertical, 10)
        .focusContentSurface(colorScheme: colorScheme, cornerRadius: AppRadius.card)
        .compatHapticSelection(selectionTrigger)
    }
}

// MARK: - Native Tab Bar

#if canImport(UIKit)
private struct NativeLiquidTabBar: UIViewRepresentable {
    @Binding var selectedTab: DockTab
    var tabs: [DockTab]
    var accentColor: UIColor
    var titles: [String]
    var forceCompactTraits: Bool = true
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> UITabBar {
        let bar = UITabBar()
        bar.delegate = context.coordinator
        bar.items = tabs.enumerated().map { idx, tab in
            let item = UITabBarItem(title: idx < titles.count ? titles[idx] : "", image: UIImage(systemName: tab.icon), selectedImage: UIImage(systemName: tab.selectedIcon))
            item.tag = tab.rawValue
            item.accessibilityIdentifier = "dock.\(tab.rawValue)"
            return item
        }
        if #available(iOS 17.0, *) { bar.traitOverrides.horizontalSizeClass = forceCompactTraits ? .compact : .unspecified }
        bar.tintColor = accentColor
        bar.selectedItem = bar.items?.first(where: { $0.tag == selectedTab.primaryDockTab.rawValue })
        return bar
    }
    func updateUIView(_ uiView: UITabBar, context: Context) {
        context.coordinator.parent = self
        uiView.tintColor = accentColor
        if #available(iOS 17.0, *) { uiView.traitOverrides.horizontalSizeClass = forceCompactTraits ? .compact : .unspecified }
        if let items = uiView.items {
            for (idx, item) in items.enumerated() where idx < titles.count {
                if item.title != titles[idx] { item.title = titles[idx] }
            }
            let targetTag = selectedTab.primaryDockTab.rawValue
            if uiView.selectedItem?.tag != targetTag {
                uiView.selectedItem = items.first(where: { $0.tag == targetTag })
            }
        }
    }
    final class Coordinator: NSObject, UITabBarDelegate {
        var parent: NativeLiquidTabBar
        init(_ parent: NativeLiquidTabBar) { self.parent = parent }
        func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
            guard let tab = DockTab(rawValue: item.tag), tab != parent.selectedTab else { return }
            parent.selectedTab = tab
        }
    }
}
#endif

// MARK: - Inline Live Scroll Wheel (Real-time Continuous Updates, iOS 17+)

struct LiveScrollWheel: View {
    let range: ClosedRange<Int>
    let unit: String
    var accessibilityTitle: String? = nil
    @Binding var selection: Int
    @Binding var isDragging: Bool
    let onLiveChange: (Int) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .title3) private var accessibleFontSize: CGFloat = 20
    private var desiredRowHeight: CGFloat { textSize.isAccessibilitySize ? max(44, accessibleFontSize * 1.45) : 38 }
    @State private var rowHeight: CGFloat = 38
    @State private var internalSelection: Int = 0
    @State private var wheelGate = FocusWheelInteractionGate()
    @GestureState private var wheelGestureActive: Bool = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous)
                .fill(Color.primary.opacity(0.08))
                .frame(height: rowHeight)

            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        Color.clear.frame(height: rowHeight)

                        ForEach(Array(range), id: \.self) { value in
                            let isSelected = value == internalSelection
                            Text(String(format: "%02d %@", value, unit))
                                .font(.system(size: textSize.isAccessibilitySize
                                    ? accessibleFontSize * (isSelected ? 1 : 0.85) : (isSelected ? 20 : 17),
                                              weight: isSelected ? .semibold : .regular, design: .rounded))
                                .lineLimit(1).minimumScaleFactor(0.65)
                                .monospacedDigit()
                                .foregroundStyle(isSelected ? Color.primary : Color.secondary.opacity(0.72))
                                .frame(maxWidth: .infinity)
                                .frame(height: rowHeight)
                                .id(value)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    guard value != internalSelection else { return }
                                    wheelGate.align(to: value)
                                    internalSelection = value
                                    selection = value
                                    onLiveChange(value)
                                    UISounds.wheelGearTick()
                                    // A deliberate tap has already chosen a
                                    // value; moving the viewport must not
                                    // write every intermediate row back.
                                    wheelGate.align(to: selection)
                                    internalSelection = selection
                                    withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.82)) {
                                        proxy.scrollTo(selection, anchor: .center)
                                    }
                                }
                        }

                        Color.clear.frame(height: rowHeight)
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollBounceBehavior(.basedOnSize)
                .focusExteriorScrollEdgesOnly()
                .modifier(LiveScrollTrackingModifier(
                    rowHeight: rowHeight,
                    range: range,
                    selection: $internalSelection,
                    acceptsGeometry: { wheelGate.allowsGeometry },
                    onUserScroll: { wheelGate.beginUserScroll() },
                    onLiveChange: { liveVal in
                        if selection != liveVal {
                            selection = liveVal
                        }
                        onLiveChange(liveVal)
                        UISounds.wheelGearTick()
                    }
                ))
                .simultaneousGesture(
                    DragGesture(minimumDistance: 2)
                        .updating($wheelGestureActive) { _, state, _ in
                            state = true
                        }
                        .onEnded { _ in
                            wheelGate.align(to: internalSelection)
                            withAnimation(reduceMotion ? nil : .compatSnappy(duration: 0.18)) {
                                proxy.scrollTo(internalSelection, anchor: .center)
                            }
                        }
                )
                .onChange(of: wheelGestureActive) { _, active in
                    if active { wheelGate.beginUserScroll() }
                    isDragging = active
                }
                .frame(height: rowHeight * 3)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: .black, location: 0.28),
                            .init(color: .black, location: 0.72),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .onAppear {
                    wheelGate.align(to: selection)
                    internalSelection = selection
                    rowHeight = desiredRowHeight
                }
                .onChange(of: desiredRowHeight) { _, height in
                    // Guard the selected plan BEFORE changing the row
                    // geometry. The old offset is not a new user choice.
                    wheelGate.align(to: selection)
                    internalSelection = selection
                    rowHeight = height
                }
                .onChange(of: selection) { _, newValue in
                    guard newValue != internalSelection else { return }
                    wheelGate.align(to: newValue)
                    internalSelection = newValue
                    withAnimation(reduceMotion ? nil : .compatSnappy(duration: 0.22)) {
                        proxy.scrollTo(newValue, anchor: .center)
                    }
                }
                .task(id: rowHeight) {
                    let requested = selection
                    wheelGate.align(to: requested)
                    internalSelection = requested
                    try? await Task.sleep(for: .milliseconds(20))
                    guard !Task.isCancelled, wheelGate.ownsAlignment(requested) else { return }
                    proxy.scrollTo(requested, anchor: .center)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityTitle ?? unit)
                .accessibilityValue("\(selection) \(unit)")
                .accessibilityAdjustableAction { direction in
                    let step: Int
                    switch direction {
                    case .increment: step = 1
                    case .decrement: step = -1
                    @unknown default: return
                    }
                    let value = FocusCompactGeometry.adjustedWheelValue(selection, step: step, range: range)
                    guard value != selection else { return }
                    wheelGate.align(to: value)
                    internalSelection = value
                    selection = value
                    onLiveChange(value)
                    // One accessible discrete change, not a cascade of
                    // intermediate values while scrolling animated rows.
                    wheelGate.align(to: selection)
                    internalSelection = selection
                    proxy.scrollTo(selection, anchor: .center)
                }
                .onDisappear {
                    wheelGate.align(to: selection)
                    isDragging = false
                }
            }
        }
        .frame(maxWidth: .infinity)
        .compatHapticSelection(internalSelection)
    }
}

private struct LiveScrollTrackingModifier: ViewModifier {
    let rowHeight: CGFloat
    let range: ClosedRange<Int>
    @Binding var selection: Int
    let acceptsGeometry: () -> Bool
    let onUserScroll: () -> Void
    let onLiveChange: (Int) -> Void

    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content
                .onScrollPhaseChange { _, phase in
                    if phase == .interacting { onUserScroll() }
                }
                .onScrollGeometryChange(for: Int.self) { geo in
                    let offsetY = geo.contentOffset.y + geo.contentInsets.top
                    let index = Int(round(offsetY / rowHeight))
                    return max(range.lowerBound, min(range.upperBound, range.lowerBound + index))
                } action: { oldVal, newVal in
                    guard acceptsGeometry(), newVal != oldVal, newVal != selection else { return }
                    selection = newVal
                    onLiveChange(newVal)
                }
        } else {
            content
                .scrollPosition(id: Binding(
                    get: { Optional(selection) },
                    set: { newValue in
                        guard acceptsGeometry(), let newValue, newValue != selection else { return }
                        selection = newValue
                        onLiveChange(newValue)
                    }
                ), anchor: .center)
        }
    }
}

private typealias LegacyPickerBox = LiveScrollWheel

private struct InlineDurationWheelCard: View {
    @Binding var hours: Int
    @Binding var minutes: Int
    @Binding var isDraggingWheel: Bool
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let accentColor: Color
    let l10n: L10n
    let availableWidth: CGFloat
    let onLiveChange: (Int) -> Void
    let onDone: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var hourWheelDragging = false
    @State private var minuteWheelDragging = false
    private var anyWheelDragging: Bool {
        FocusIdleWheelPublicationGate.anyWheelDragging(hours: hourWheelDragging, minutes: minuteWheelDragging)
    }
    var body: some View {
        let compact = FocusCompactGeometry.compactControls(width: max(0, availableWidth - 32),
            accessibilityText: textSize.isAccessibilitySize, minimum: 180)
        let headerLayout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5))
            : AnyLayout(HStackLayout())
        let wheelLayout = compact
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 10))
        return VStack(spacing: 12) {
            headerLayout {
                Text(l10n.adjustDuration).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                if !compact { Spacer() }
                Button { onDone() } label: {
                    Text(l10n.done).font(.subheadline.weight(.semibold)).foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .frame(minWidth: 64, minHeight: 44)
                        .background(Capsule().fill(accentColor.opacity(0.16)))
                        .contentShape(Capsule())
                }
                .buttonStyle(SpringCapsuleStyle())
            }
            wheelLayout {
#if canImport(UIKit)
                LegacyPickerBox(range: 0...12, unit: l10n.hourUnitShort, accessibilityTitle: l10n.timerHoursLabel,
                    selection: $hours, isDragging: $hourWheelDragging) { newH in
                    onLiveChange(max(0, newH * 60 + minutes))
                }
                LegacyPickerBox(range: 0...59, unit: l10n.minuteUnitShort, accessibilityTitle: l10n.timerMinutesLabel,
                    selection: $minutes, isDragging: $minuteWheelDragging) { newM in
                    onLiveChange(max(0, hours * 60 + newM))
                }
#endif
            }
        }
        .padding(16)
        .focusContentSurface(colorScheme: colorScheme, cornerRadius: AppRadius.card)
        .onChange(of: anyWheelDragging) { _, dragging in isDraggingWheel = dragging }
        .onDisappear {
            hourWheelDragging = false
            minuteWheelDragging = false
            isDraggingWheel = false
        }
    }
}

// MARK: - Frosted Dock

/// Only the OS's vertical-bar context uses this rail. Same four real
/// selections, native symbols, accessible names and glass press response;
/// the owner's standard bottom UITabBar and direct page switching remain.
private struct FocusVerticalDock: View {
    @Binding var selectedTab: DockTab
    let accentColor: Color
    let colorScheme: ColorScheme
    let useLiquidGlass: Bool
    let l10n: L10n

    private var items: some View {
        VStack(spacing: 4) {
            ForEach(DockTab.primaryTabs) { tab in
                let selected = selectedTab.primaryDockTab == tab
                Button {
                    guard !selected else { return }
                    selectedTab = tab
                } label: {
                    Image(systemName: selected ? tab.selectedIcon : tab.icon)
                        .font(.system(size: 20, weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected ? focusReadableAccent(for: accentColor, colorScheme: colorScheme) : Color.primary)
                        .frame(width: 44, height: 44)
                        .background {
                            if selected { Capsule().fill(accentColor.opacity(colorScheme == .dark ? 0.24 : 0.15)) }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(SpringCapsuleStyle(pressedScale: 0.94))
                .accessibilityLabel(l10n.tabTitle(tab))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("dock.\(tab.rawValue)")
            }
        }
    }

    var body: some View {
        ViewThatFits(in: .vertical) {
            items
            ScrollView(.vertical, showsIndicators: false) { items }
                .scrollBounceBehavior(.basedOnSize)
        }
        .padding(4)
        .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme)
        .frame(width: 56)
        .padding(.vertical, 4)
    }
}

private struct FrostedEdgeDock: View {
    @Binding var selectedTab: DockTab
    let accentColor: Color
    let colorScheme: ColorScheme
    let l10n: L10n
    let maxWidth: CGFloat
    let nativeFrost: Bool
    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(nativeFrost ? Color.clear : Color.primary.opacity(0.14)).frame(height: 0.5)
            HStack(spacing: 0) {
                ForEach(DockTab.primaryTabs) { tab in
                    let isSelected = tab == selectedTab.primaryDockTab
                    Button {
                        guard tab != selectedTab else { return }
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) { selectedTab = tab }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: isSelected ? tab.selectedIcon : tab.icon).font(.system(size: 20, weight: isSelected ? .semibold : .regular)).frame(height: 24)
                            Text(l10n.tabTitle(tab)).font(.system(size: 10, weight: isSelected ? .semibold : .medium)).lineLimit(1)
                        }
                        .foregroundStyle(isSelected ? focusReadableAccent(for: accentColor, colorScheme: colorScheme) : Color.secondary)
                        .frame(maxWidth: .infinity).padding(.vertical, 6)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SpringCapsuleStyle(shape: RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous), pressedScale: 0.94))
                    .accessibilityIdentifier("dock.\(tab.rawValue)")
                }
            }
            .frame(maxWidth: maxWidth).frame(maxWidth: .infinity)
        }
        .background(alignment: .bottom) {
            if !nativeFrost {
                Rectangle().fill(.ultraThinMaterial)
                    .overlay((colorScheme == .dark ? Color.black : Color.white).opacity(0.32))
                    .ignoresSafeArea(edges: .bottom)
            }
        }
    }
}

// MARK: - Readiness Engine (Normalized Weights)

enum ReadinessEngine {
    static func evaluate(_ s: ReadinessSignals) -> ReadinessSnapshot {
        let computedScore = score(s)
        let level: ReadinessLevel = computedScore < 45 ? .low : (computedScore > 72 ? .high : .moderate)
        // Keep the compatibility field for the old value model, but the
        // actual UI uses the current structured reasons in its chosen language.
        let reasonText = L10n(lang: .zhHans).healthReadinessReason(s.reasonParts)
        switch level {
        case .low:
            return ReadinessSnapshot(level: .low, reason: reasonText, recommendedFocusMinutes: 8, recommendedBreakMinutes: 5, suggestedStartAction: "先做 8 分钟，只完成第一小步", generatedAt: Date(), source: "healthkit")
        case .moderate:
            return ReadinessSnapshot(level: .moderate, reason: reasonText, recommendedFocusMinutes: 25, recommendedBreakMinutes: 5, suggestedStartAction: "直接开始 25 分钟", generatedAt: Date(), source: "healthkit")
        case .high:
            return ReadinessSnapshot(level: .high, reason: reasonText, recommendedFocusMinutes: 45, recommendedBreakMinutes: 10, suggestedStartAction: "状态不错，45 分钟，中间别切窗口", generatedAt: Date(), source: "healthkit")
        }
    }
    private static func score(_ s: ReadinessSignals) -> Double {
        var delta = 0.0
        var totalWeight = 0.0
        if let r = s.sleepRatio {
            let adj = r < 0.85 ? (r - 0.85) * 120 : min((r - 1.0) * 30, 12)
            delta += adj * 0.45; totalWeight += 0.45
        }
        if let d = s.rhrDelta {
            let adj = d > 5 ? -min((d - 5) * 4, 25) : (d < -2 ? 4 : 0)
            delta += adj * 0.25; totalWeight += 0.25
        }
        if let h = s.hrvRatio {
            let adj = h < 0.8 ? (h - 0.8) * 60 : min((h - 1.0) * 20, 8)
            delta += adj * 0.15; totalWeight += 0.15
        }
        if let l = s.yesterdayLoad {
            let adj = l > 1.4 ? -min((l - 1.4) * 25, 15) : 0
            delta += adj * 0.15; totalWeight += 0.15
        }
        guard totalWeight > 0 else { return 60 }
        return max(0, min(100, 60.0 + delta / totalWeight))
    }
    static func recommendMinutes(for load: CognitiveLoad, level: ReadinessLevel) -> Int {
        switch (load, level) {
        case (.high, .low): return 10
        case (.high, .moderate): return 25
        case (.high, .high): return 45
        case (.medium, .low): return 15
        case (.medium, .moderate): return 25
        case (.medium, .high): return 45
        case (.low, .low): return 25
        case (.low, .moderate): return 30
        case (.low, .high): return 45
        case (.recovery, _): return 15
        }
    }
}

// MARK: - HealthKit Service (Shared HKHealthStore)

@MainActor
final class HealthKitService: ObservableObject {
    private struct Reading {
        let scope: FocusHealthReadScope
        let signals: ReadinessSignals
        let snapshot: ReadinessSnapshot?
    }
    // Publish a coherent metric/snapshot pair. Old readings are never used
    // even between a day/time-zone change and the next SwiftUI redraw.
    @Published private var reading: Reading?
    @Published private var expiredReading = false
    @Published var hasRequestedAuthorization: Bool = false
    @Published var isRequestingAuthorization: Bool = false
    @Published var isAvailable: Bool = false

    private var currentReading: Reading? {
        guard hasRequestedAuthorization, let reading,
              reading.scope.isCurrent(at: Date(), calendar: .current) else { return nil }
        return reading
    }
    var snapshot: ReadinessSnapshot? { currentReading?.snapshot }
    var latestSignals: ReadinessSignals? { currentReading?.signals }
    var currentReadinessReasons: [FocusHealthReadinessReason]? {
        guard let reading = currentReading, reading.snapshot != nil else { return nil }
        return reading.signals.reasonParts
    }
    var needsCurrentReading: Bool {
        hasRequestedAuthorization && (expiredReading || (reading != nil && currentReading == nil))
    }

    func discardExpiredReading() {
        guard let reading, !reading.scope.isCurrent(at: Date(), calendar: .current) else { return }
        // Release stale health samples; do not turn this into another read.
        self.reading = nil
        expiredReading = true
    }
#if canImport(HealthKit)
    private let store = HKHealthStore()
    private var readTypes: Set<HKObjectType> {
        var set: Set<HKObjectType> = []
        if let t = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) { set.insert(t) }
        if let t = HKObjectType.quantityType(forIdentifier: .restingHeartRate) { set.insert(t) }
        if let t = HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN) { set.insert(t) }
        if let t = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) { set.insert(t) }
        return set
    }
#endif
    var hasReadableData: Bool { latestSignals?.hasReadableMetrics == true }

    private let authorizationRequestedKey = "healthkit.read.authorization.requested.v1"
    private var refreshGeneration: UInt64 = 0
    private var activeRefreshID: UUID?
    private var activeAuthorizationID: UUID?

    init() {
        self.hasRequestedAuthorization = UserDefaults.standard.bool(forKey: authorizationRequestedKey)
#if canImport(HealthKit)
        self.isAvailable = HKHealthStore.isHealthDataAvailable()
#else
        self.isAvailable = false
#endif
    }
    func requestAuthorization() async -> Bool {
#if canImport(HealthKit)
        guard HKHealthStore.isHealthDataAvailable(), activeAuthorizationID == nil else { return false }
        let generation = refreshGeneration
        let requestID = UUID()
        activeAuthorizationID = requestID
        isRequestingAuthorization = true
        defer {
            if activeAuthorizationID == requestID {
                activeAuthorizationID = nil
                isRequestingAuthorization = false
            }
        }
        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
            // A user may disable access while the system sheet is open.
            // Ignore the late completion if the request was invalidated.
            guard generation == refreshGeneration, activeAuthorizationID == requestID else { return false }
            // A successful request is not proof that HealthKit read access was granted.
            self.hasRequestedAuthorization = true
            UserDefaults.standard.set(true, forKey: authorizationRequestedKey)
            return true
        } catch {
            // A late *failure* is just as stale as a late success.
            guard generation == refreshGeneration, activeAuthorizationID == requestID else { return false }
            self.hasRequestedAuthorization = false
            UserDefaults.standard.set(false, forKey: authorizationRequestedKey)
            return false
        }
#else
        return false
#endif
    }
    func refresh() async {
#if canImport(HealthKit)
        discardExpiredReading()
        guard isAvailable, hasRequestedAuthorization, activeRefreshID == nil,
              let scope = FocusHealthReadScope(at: Date(), calendar: .current) else { return }
        let refreshID = UUID()
        activeRefreshID = refreshID
        defer {
            if activeRefreshID == refreshID { activeRefreshID = nil }
        }
        let generation = refreshGeneration
        let hkStore = self.store
        async let sleepL = Self.querySleepLastNight(store: hkStore, scope: scope)
        async let sleepM = Self.querySleepMedian7Days(store: hkStore, scope: scope)
        async let rhrT = Self.queryRestingHeartRateToday(store: hkStore, scope: scope)
        async let rhrM = Self.queryRestingHeartRateMedian7Days(store: hkStore, scope: scope)
        async let hrvT = Self.queryHRVToday(store: hkStore, scope: scope)
        async let hrvM = Self.queryHRVMedian7Days(store: hkStore, scope: scope)
        async let actY = Self.queryYesterdayActivity(store: hkStore, scope: scope)
        async let actM = Self.queryActivityMedian7Days(store: hkStore, scope: scope)
        let (sL, sM, rT, rM, hT, hM, aY, aM) = await (sleepL, sleepM, rhrT, rhrM, hrvT, hrvM, actY, actM)
        guard generation == refreshGeneration, activeRefreshID == refreshID else { return }
        guard scope.isCurrent(at: Date(), calendar: .current) else {
            discardExpiredReading()
            expiredReading = true
            return
        }
        let sleep = FocusSleepWindowPolicy.positive(sL)
        let resting = FocusSleepWindowPolicy.positive(rT)
        let restingBaseline = FocusSleepWindowPolicy.positive(rM)
        let hrv = FocusSleepWindowPolicy.positive(hT)
        let activity = FocusSleepWindowPolicy.nonnegative(aY)
        let signals = ReadinessSignals(
            sleepRatio: FocusSleepWindowPolicy.ratio(sleep, sM),
            rhrDelta: resting.flatMap { value in restingBaseline.map { value - $0 } },
            hrvRatio: FocusSleepWindowPolicy.ratio(hrv, hM),
            yesterdayLoad: FocusSleepWindowPolicy.ratio(activity, aM),
            sleepHours: sleep, restingHeartRateBPM: resting,
            hrvMilliseconds: hrv, yesterdayActiveEnergyKcal: activity
        )
        let snap = signals.hasReadableMetrics && signals.hasEnoughForReadiness
            ? ReadinessEngine.evaluate(signals) : nil
        // Replace with this exact result even when permission yielded no
        // samples or comparisons. Never resurrect a previous estimate.
        reading = Reading(scope: scope, signals: signals, snapshot: snap)
        expiredReading = false
#endif
    }

    func clear() {
        // Invalidate in-flight HealthKit queries so they cannot repopulate cleared data.
        refreshGeneration &+= 1
        activeRefreshID = nil
        activeAuthorizationID = nil
        isRequestingAuthorization = false
        reading = nil
        expiredReading = false
        hasRequestedAuthorization = false
        UserDefaults.standard.set(false, forKey: authorizationRequestedKey)
    }
#if canImport(HealthKit)
    nonisolated private static func sleepInterval(for sample: HKCategorySample) -> DateInterval? {
        guard sample.endDate > sample.startDate,
              let value = HKCategoryValueSleepAnalysis(rawValue: sample.value),
              [.asleepCore, .asleepDeep, .asleepREM, .asleepUnspecified].contains(value) else {
            return nil
        }
        return DateInterval(start: sample.startDate, end: sample.endDate)
    }

    nonisolated private static func querySleepLastNight(store: HKHealthStore, scope: FocusHealthReadScope) async -> Double? {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
        guard let window = scope.lastNight else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: window.start, end: window.end, options: [])
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKCategorySample] else { continuation.resume(returning: nil); return }
                let intervals = samples.compactMap { sleepInterval(for: $0) }
                continuation.resume(returning: FocusSleepWindowPolicy.sleepHours(intervals, in: window))
            }
            store.execute(q)
        }
    }
    nonisolated private static func querySleepMedian7Days(store: HKHealthStore, scope: FocusHealthReadScope) async -> Double? {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
        let windows = scope.precedingNights
        guard let start = windows.first?.start, let end = windows.last?.end else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKCategorySample] else { continuation.resume(returning: nil); return }
                let intervals = samples.compactMap { sleepInterval(for: $0) }
                let vals = windows.compactMap { FocusSleepWindowPolicy.sleepHours(intervals, in: $0) }
                continuation.resume(returning: BaselineMath.median(vals, minimumCount: 3))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryRestingHeartRateToday(store: HKHealthStore, scope: FocusHealthReadScope) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: scope.day.start, end: scope.referenceDate, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: 1, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { _, samples, _ in
                guard let s = samples?.first as? HKQuantitySample,
                      scope.containsCurrentSample(start: s.startDate) else { continuation.resume(returning: nil); return }
                continuation.resume(returning: s.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute())))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryRestingHeartRateMedian7Days(store: HKHealthStore, scope: FocusHealthReadScope) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: scope.baselineStart, end: scope.day.start, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKQuantitySample], !samples.isEmpty else { continuation.resume(returning: nil); return }
                var daily: [Date: [Double]] = [:]
                for sample in samples where scope.containsBaselineSample(start: sample.startDate) {
                    let value = sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                    guard FocusSleepWindowPolicy.positive(value) != nil else { continue }
                    let day = scope.calendar.startOfDay(for: sample.startDate)
                    daily[day, default: []].append(value)
                }
                continuation.resume(returning: BaselineMath.medianOfDailySamples(daily, minimumDays: 3))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryHRVToday(store: HKHealthStore, scope: FocusHealthReadScope) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: scope.day.start, end: scope.referenceDate, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: 1, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { _, samples, _ in
                guard let s = samples?.first as? HKQuantitySample,
                      scope.containsCurrentSample(start: s.startDate) else { continuation.resume(returning: nil); return }
                continuation.resume(returning: s.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli)))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryHRVMedian7Days(store: HKHealthStore, scope: FocusHealthReadScope) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: scope.baselineStart, end: scope.day.start, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKQuantitySample], !samples.isEmpty else { continuation.resume(returning: nil); return }
                var daily: [Date: [Double]] = [:]
                for sample in samples where scope.containsBaselineSample(start: sample.startDate) {
                    let value = sample.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))
                    guard FocusSleepWindowPolicy.positive(value) != nil else { continue }
                    let day = scope.calendar.startOfDay(for: sample.startDate)
                    daily[day, default: []].append(value)
                }
                continuation.resume(returning: BaselineMath.medianOfDailySamples(daily, minimumDays: 3))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryYesterdayActivity(store: HKHealthStore, scope: FocusHealthReadScope) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: scope.yesterdayStart, end: scope.day.start, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, stats, _ in
                guard let sum = stats?.sumQuantity() else { continuation.resume(returning: nil); return }
                continuation.resume(returning: sum.doubleValue(for: .kilocalorie()))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryActivityMedian7Days(store: HKHealthStore, scope: FocusHealthReadScope) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else { return nil }
        let start = scope.baselineStart, end = scope.day.start
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKStatisticsCollectionQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum, anchorDate: start, intervalComponents: DateComponents(calendar: scope.calendar, timeZone: scope.calendar.timeZone, day: 1))
            q.initialResultsHandler = { _, collection, _ in
                guard let collection = collection else { continuation.resume(returning: nil); return }
                var vals: [Double] = []
                let window = scope.baselineWindow
                collection.enumerateStatistics(from: start, to: end) { stat, _ in
                    guard FocusSleepWindowPolicy.completeDay(start: stat.startDate, end: stat.endDate, within: window) else { return }
                    if let sum = stat.sumQuantity(), let value = FocusSleepWindowPolicy.nonnegative(sum.doubleValue(for: .kilocalorie())) { vals.append(value) }
                }
                continuation.resume(returning: BaselineMath.median(vals, minimumCount: 3))
            }
            store.execute(q)
        }
    }
#endif
}

// MARK: - Readiness Card

// MARK: - Living Focus Companion

private struct FocusBuddyView: View {
    let l10n: L10n
    var action: MoriAction? = nil
    var motionIntensity: Double = 0.3
    var isActive: Bool = true
    var isFocusActive: Bool = false
    var prefersReducedCadence: Bool = false
    var chatPhase: MoriChatPhase = .idle
    var energyBand: MoriEnergyBand = .balanced
    var appearance: MoriAppearance = .pearl
    let onInteract: (Int) -> Void
    var captureTransitionTarget: Bool = false
    var captureTransitionSource: Bool = false
    var onFirstFrameReady: (() -> Void)? = nil
    private let buddyWidth: CGFloat = 142
    private let buddyHeight: CGFloat = 126
    @Environment(\.colorScheme) private var buddyColorScheme

    var body: some View {
        // There is deliberately one renderer in every phase. The sphere never
        // swaps from a SwiftUI Circle to a second particle view: its surface,
        // eyes, and particle motion morph together in the same Metal timeline.
        MoriParticleView(
            action: action,
            chatPhase: chatPhase,
            energyBand: energyBand,
            motionIntensity: motionIntensity,
            isActive: isActive,
            isFocusActive: isFocusActive,
            prefersReducedCadence: prefersReducedCadence,
            appearance: appearance,
            onFirstFrameReady: onFirstFrameReady
        )
        .frame(width: 112, height: 112)
        .background {
            GeometryReader { proxy in
                // Both endpoints are measured on the actual 112pt Metal
                // renderer, in window coordinates. NavigationStack can host
                // its content in a separate UIKit subtree; a named ancestor
                // coordinate space may resolve differently in that subtree.
                let globe = proxy.frame(in: .global)
                Color.clear
                    .preference(key: MoriHeroFramePreferenceKey.self,
                                value: captureTransitionTarget ? globe : .zero)
                    .preference(key: MoriSourceFramePreferenceKey.self,
                                value: captureTransitionSource ? globe : .zero)
            }
        }
        .frame(width: buddyWidth, height: buddyHeight)
        .background {
            if buddyColorScheme == .dark && (captureTransitionSource || captureTransitionTarget) {
                // Soft ambient contrast at both measured endpoints in a dark theme.
                // Passive ambient contrast only; the selected pearl material
                // and the actual particle silhouette remain untouched.
                RadialGradient(colors: [.white.opacity(0.25), .clear],
                               center: .center, startRadius: 0, endRadius: 64)
                    .allowsHitTesting(false)
            }
        }
        .contentShape(Circle())
        .onTapGesture(perform: interact)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(l10n.assistantLabel)
        .accessibilityHint(l10n.assistantTouchHint)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { interact() }
    }

    private func interact() {
        onInteract(1)
        HapticCompat.light()
    }
}

private struct MoriSourceFramePreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero

    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next != .zero { value = next }
    }
}

private struct MoriHeroFramePreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero

    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next != .zero { value = next }
    }
}

// There is no separate reading handle or scroll-driven input collapse.
private struct MoriHealthMetric: Identifiable {
    let id: String
    let title: String
    let value: String
    let detail: String
}

// Apply one inset on all four sides of the local safe content column.
// Keep padding outside native glass so it never changes the button shape.
private extension View {
    func equalChromeInsets(_ inset: CGFloat, column: CGFloat, alignment: Alignment = .center) -> some View {
        self.padding(.all, inset)
            .frame(maxWidth: column, alignment: alignment)
            .frame(maxWidth: .infinity)
    }
}

private struct FocusNativeCircularButtonStyle: ViewModifier {
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme

    @ViewBuilder
    func body(content: Content) -> some View {
        if useLiquidGlass, #available(iOS 26.0, macOS 26.0, *) {
            content.buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                .controlSize(.small)
                .tint(.primary)
                .frame(minWidth: 44, minHeight: 44)
        } else {
            content.buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.small)
                .frame(minWidth: 44, minHeight: 44)
        }
    }
}

private struct MoriCloseControl: View {
    let l10n: L10n
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 18, height: 18)
            .contentShape(Circle())
        }
        .modifier(FocusNativeCircularButtonStyle(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme))
        .accessibilityLabel(l10n.moriCloseLabel)
        .accessibilityIdentifier("mori.close")
    }
}

/// During travel the chrome follows the whole-component reveal. After the
/// particle renderer hands off, mount the actual controls in their native
/// layout, without an animatable offset on their accessibility projection.
/// Both branches meet at full opacity and zero translation.
private struct MoriLiveChromeReveal: ViewModifier {
    let settled: Bool
    let progress: Double
    let start: Double
    let end: Double
    let travel: CGFloat

    func body(content: Content) -> some View {
        // Keep one structural identity: switching between two branches here
        // used to dismantle and re-create the actual UIKit composer as the
        // travelling renderer handed off or began its return.
        content.modifier(MoriComponentReveal(progress: settled ? 1 : progress,
                                             start: start, end: end, travel: travel))
            .allowsHitTesting(settled)
            .accessibilityHidden(!settled)
    }
}

// The view owns its delegate. The surrounding controls can dismiss this
// exact editor or inspect the current IME state without owning a second copy.
private final class MoriComposerInput {
    weak var editor: UITextView?
}

// The editable surface itself owns the native hit target and accessibility
// identity. A SwiftUI multiline TextField's inner label was exposed with a
// 20-point AX frame despite a 44-point outer frame, causing intermittent taps.
private struct MoriNativeComposer: UIViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    @Binding var composing: Bool
    let input: MoriComposerInput
    let available: Bool
    let dockAllowed: Bool
    let dockDragging: Bool
    let dockLeftLabel: String
    let dockRightLabel: String
    let placeholder: String
    let accentColor: Color
    let colorScheme: ColorScheme
    let onSubmit: () -> Void
    let onDismissKeyboard: () -> Void
    let keyboardDismissLabel: String
    let onDockStart: () -> Bool
    let onDockChange: (CGSize) -> Void
    let onDockEnd: (CGSize) -> Void
    let onDockCancel: () -> Void
    let onDockAccessibility: (MoriComposerDockSide) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.isEditable = true
        view.isSelectable = true
        view.isScrollEnabled = true
        view.showsVerticalScrollIndicator = false
        view.alwaysBounceVertical = false
        view.textContainer.lineFragmentPadding = 0
        view.textContainer.widthTracksTextView = true
        view.adjustsFontForContentSizeCategory = true
        view.returnKeyType = .send
        view.enablesReturnKeyAutomatically = true
        view.accessibilityIdentifier = "mori.composer"
        input.editor = view
        view.isAccessibilityElement = true
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.delegate = context.coordinator
        let accessory = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        let dismiss = UIBarButtonItem(image: UIImage(systemName: "keyboard.chevron.compact.down"), style: .plain, target: context.coordinator, action: #selector(Coordinator.dismissKeyboard))
        dismiss.accessibilityLabel = keyboardDismissLabel
        dismiss.accessibilityIdentifier = "mori.keyboard.dismiss"
        accessory.items = [UIBarButtonItem(systemItem: .flexibleSpace), dismiss]
        accessory.autoresizingMask = [.flexibleWidth]
        accessory.sizeToFit()
        view.inputAccessoryView = accessory
        // Text taps/selection stay UIKit's own. Only a deliberate hold
        // on the actual inactive editor can claim a docking gesture.
        let dock = UILongPressGestureRecognizer(target: context.coordinator,
                                                action: #selector(Coordinator.handleDock(_:)))
        dock.minimumPressDuration = 0.36
        dock.allowableMovement = 14
        dock.cancelsTouchesInView = true
        dock.delegate = context.coordinator
        context.coordinator.dockRecognizer = dock
        view.addGestureRecognizer(dock)
        configure(view)
        view.text = text
        return view
    }

    private func configure(_ view: UITextView) {
        let font = UIFont.preferredFont(forTextStyle: .subheadline, compatibleWith: view.traitCollection)
        if view.font != font { view.font = font }
        let inset = max(8, (44 - font.lineHeight) / 2)
        let insets = UIEdgeInsets(top: inset, left: 0, bottom: inset, right: 0)
        if view.textContainerInset != insets { view.textContainerInset = insets }
        view.textColor = colorScheme == .dark ? .white : .black
        view.tintColor = UIColor(accentColor)
        view.keyboardAppearance = colorScheme == .dark ? .dark : .light
        view.accessibilityLabel = placeholder
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.parent = self
        (view.inputAccessoryView as? UIToolbar)?.items?.last?.accessibilityLabel = keyboardDismissLabel
        // Retain the native selection and identity during both docking and
        // reading. A hidden editor must not intercept touches or VoiceOver.
        if available, input.editor !== view { input.editor = view }
        // Disabling the same native UITextView while it owns the hold
        // would cancel the recognizer mid-flight. Keep it alive but do not
        // enable a new edit while the physical docking gesture is active.
        view.isUserInteractionEnabled = available || dockDragging
        view.isAccessibilityElement = available
        view.accessibilityElementsHidden = !available
        if dockAllowed && !view.isFirstResponder {
            view.accessibilityCustomActions = [
                UIAccessibilityCustomAction(name: dockLeftLabel, target: context.coordinator, selector: #selector(Coordinator.dockLeft)),
                UIAccessibilityCustomAction(name: dockRightLabel, target: context.coordinator, selector: #selector(Coordinator.dockRight))
            ]
        } else { view.accessibilityCustomActions = nil }
        configure(view)
        // Do not replace marked Chinese/Japanese/etc. IME composition, or
        // reset the user's caret when SwiftUI updates unrelated animation state.
        if view.markedTextRange == nil && view.text != text {
            view.text = text
            view.invalidateIntrinsicContentSize()
        }
        // Focus follows UIKit. Only explicit close, health or send actions
        // resign it; a stale SwiftUI update cannot undo a fresh native tap.
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView view: UITextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
        let font = view.font ?? UIFont.preferredFont(forTextStyle: .subheadline)
        let verticalInsets = view.textContainerInset.top + view.textContainerInset.bottom
        let minHeight = max(44, ceil(font.lineHeight + verticalInsets))
        let maxHeight = max(minHeight, ceil(3 * font.lineHeight + verticalInsets))
        let natural = view.sizeThatFits(CGSize(width: width, height: CGFloat.greatestFiniteMagnitude)).height
        return CGSize(width: width, height: min(maxHeight, max(minHeight, ceil(natural))))
    }

    static func dismantleUIView(_ view: UITextView, coordinator: Coordinator) {
        if coordinator.parent.input.editor === view { coordinator.parent.input.editor = nil }
        view.delegate = nil
        view.resignFirstResponder()
    }

    final class Coordinator: NSObject, UITextViewDelegate, UIGestureRecognizerDelegate {
        var parent: MoriNativeComposer
        weak var dockRecognizer: UILongPressGestureRecognizer?
        private var dockOrigin: CGPoint?

        init(_ parent: MoriNativeComposer) { self.parent = parent }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard gestureRecognizer === dockRecognizer, let editor = gestureRecognizer.view as? UITextView else { return true }
            // While editing, UIKit's native selection, caret and input
            // method have exclusive ownership of long presses.
            return parent.dockAllowed && !editor.isFirstResponder && editor.markedTextRange == nil
        }

        @objc func handleDock(_ gesture: UILongPressGestureRecognizer) {
            let point = gesture.location(in: gesture.view?.window)
            switch gesture.state {
            case .began:
                guard parent.onDockStart() else { return }
                dockOrigin = point
            case .changed, .ended:
                guard let origin = dockOrigin else { return }
                let delta = CGSize(width: point.x - origin.x, height: point.y - origin.y)
                if gesture.state == .ended {
                    dockOrigin = nil
                    parent.onDockEnd(delta)
                } else { parent.onDockChange(delta) }
            case .cancelled, .failed:
                if dockOrigin != nil { dockOrigin = nil; parent.onDockCancel() }
            default: break
            }
        }

        @objc func dismissKeyboard() { parent.onDismissKeyboard() }

        @objc func dockLeft() -> Bool {
            guard parent.dockAllowed else { return false }
            parent.onDockAccessibility(.leading)
            return true
        }

        @objc func dockRight() -> Bool {
            guard parent.dockAllowed else { return false }
            parent.onDockAccessibility(.trailing)
            return true
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.focused = true
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            // Commit the editor's final autocorrection/dictation result. A
            // detached editor cannot replace a newly mounted editor's draft.
            guard parent.input.editor === textView else { return }
            if textView.markedTextRange == nil { parent.text = textView.text ?? "" }
            parent.composing = false
            parent.focused = false
        }
        func textViewDidChange(_ textView: UITextView) {
            guard parent.input.editor === textView else { return }
            parent.composing = textView.markedTextRange != nil
            parent.text = textView.text ?? ""
            textView.invalidateIntrinsicContentSize()
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            // Selecting a candidate can end composition without changing text.
            guard textView.isFirstResponder else { return }
            let marked = textView.markedTextRange != nil
            if parent.composing != marked { parent.composing = marked }
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText replacement: String) -> Bool {
            // An IME candidate confirmation is not a message submission.
            guard replacement == "\n", textView.markedTextRange == nil else { return true }
            guard parent.input.editor === textView, textView.isFirstResponder else { return false }
            parent.text = textView.text ?? ""
            parent.onSubmit()
            return false
        }
    }
}

private enum MoriComposerDockSide: Equatable {
    case leading, trailing
}

/// All coordinates are inside the actual keyboard-safe screen viewport.
/// The resting composer keeps its native layout; only a deliberate grip
/// drag may park it. No horizontal swipe on chat content changes this state.
private struct MoriComposerDockGeometry {
    let viewport: CGSize
    let composerHeight: CGFloat
    let composerRowHeight: CGFloat
    let headerHeight: CGFloat

    // Only the parked chrome turns vertical. The original bottom composer
    // and its native grip remain horizontal and share the same glass ID.
    static let visualWidth = MoriComposerParkedEdge.visualWidth
    static let visualHeight: CGFloat = 48
    static let indicatorWidth: CGFloat = 3
    static let indicatorHeight: CGFloat = 34
    static let hitWidth = MoriComposerParkedEdge.hitWidth
    static let hitHeight: CGFloat = 60
    static let edgeBackWidth: CGFloat = 28

    var hasRoom: Bool {
        viewport.width >= 168 && viewport.height >= max(160, headerHeight + Self.hitHeight + 6)
    }
    var horizontalLimit: CGFloat { max(0, viewport.width / 2 - 22) }
    var gripY: CGFloat { max(0, viewport.height - 8 - composerRowHeight / 2) }
    var safeTop: CGFloat { min(max(38, headerHeight + 35), max(38, viewport.height - 38)) }
    var safeBottom: CGFloat { max(safeTop, viewport.height - 36) }

    func offset(_ translation: CGSize) -> CGSize {
        CGSize(width: min(horizontalLimit, max(-horizontalLimit, translation.width)),
               height: min(0, max(safeTop - gripY, translation.height)))
    }

    func pose(_ translation: CGSize, contentWidth: CGFloat) -> MoriComposerDragPose {
        MoriComposerDragPose.resolve(translation: translation, clamped: offset(translation),
                                     viewportWidth: viewport.width, contentWidth: contentWidth,
                                     travelLimit: horizontalLimit)
    }

    func destination(_ translation: CGSize) -> (MoriComposerDockSide, CGFloat)? {
        guard hasRoom,
              abs(translation.width) >= max(62, viewport.width * 0.20) else { return nil }
        let side: MoriComposerDockSide = translation.width < 0 ? .leading : .trailing
        let y = min(safeBottom, max(safeTop, gripY + translation.height))
        return (side, y / max(1, viewport.height))
    }

    func center(side: MoriComposerDockSide, fraction: CGFloat) -> CGPoint {
        // The material and its full hit target mirror at both edges.
        // The composer's foreground is above the edge-back detector.
        let x = MoriComposerParkedEdge.hitCenterX(viewportWidth: viewport.width, leading: side == .leading)
        return CGPoint(x: x,
                       y: min(safeBottom, max(safeTop, viewport.height * fraction)))
    }

    func visualCenter(side: MoriComposerDockSide, fraction: CGFloat) -> CGPoint {
        let hit = center(side: side, fraction: fraction)
        return CGPoint(x: MoriComposerParkedEdge.visualCenterX(hitCenterX: hit.x, leading: side == .leading), y: hit.y)
    }
}

/// The bottom control follows the real containing-device curvature with
/// a rounded minimum when it is away from the corners. The vertical parked
/// control deliberately remains a narrow capsule. Every outline uses this
/// same public shape; no private hardware corner-radius constant is needed.
private enum MoriComposerChromeShape {
    @available(iOS 26.0, macOS 26.0, *)
    static var bottom: ConcentricRectangle {
        ConcentricRectangle(corners: .concentric(minimum: .fixed(24)), isUniform: false)
    }
}

/// Native glass now belongs to one common GlassEffectContainer and one ID.
/// The pre-iOS 26 material fallback keeps a single matched geometry identity,
/// but never runs that second animation on top of the native glass match.
private enum MoriComposerSurface: Hashable {
    case bottom
}

private struct MoriComposerSurfacePreference: PreferenceKey {
    static var defaultValue: [MoriComposerSurface: Anchor<CGRect>] = [:]
    static func reduce(value: inout [MoriComposerSurface: Anchor<CGRect>], nextValue: () -> [MoriComposerSurface: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { _, next in next })
    }
}

private struct MoriComposerGlass: View {
    let cornerRadius: CGFloat
    let edgeAmount: CGFloat
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let namespace: Namespace.ID

    @ViewBuilder
    var body: some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            surface(ConcentricRectangle(corners: .concentric(minimum: .fixed(cornerRadius)), isUniform: false))
        } else {
            surface(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }

    @ViewBuilder
    private func surface<S: Shape>(_ shape: S) -> some View {
        let edge = min(1, max(0, edgeAmount))
        let ink = colorScheme == .dark ? Color.white : Color.black
        // A real slim glass capsule must remain visible over a plain white
        // or plain black theme, even when the ambient light is at its minimum.
        let tint = ink.opacity(0.045 + 0.095 * edge)
        let rim = ink.opacity(0.13 + 0.28 * edge)
        if useLiquidGlass, #available(iOS 26.0, macOS 26.0, *) {
            Color.clear
                .glassEffect(.regular.tint(tint), in: shape)
                .glassEffectID("composer-glass", in: namespace)
                .glassEffectTransition(.identity)
                .overlay(shape.stroke(rim, lineWidth: 1.15).clipShape(shape))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else {
            shape.fill(.ultraThinMaterial)
                .overlay(shape.fill(tint))
                .overlay(shape.stroke(rim, lineWidth: 1.15).clipShape(shape))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Actual broad, softly diffused light fields. Glow, fine border color and
/// opacity field share one slow phase. The opacity field is applied only to
/// this non-interactive decorative light, never to the native editor or glass.
/// No bright tip, traced path, moving clipping rectangle or marching light.
private struct MoriComposerLight: View {
    let ink: Color
    let docked: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @State private var began = Date()

    @ViewBuilder
    var body: some View {
        Group {
            if docked { illuminate(Capsule()) }
            else if #available(iOS 26.0, macOS 26.0, *) { illuminate(MoriComposerChromeShape.bottom) }
            else { illuminate(Capsule()) }
        }
        .onAppear { began = Date() }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func illuminate<S: Shape>(_ shape: S) -> some View {
        if reduceMotion {
            field(shape, motion: MoriAmbientFieldProfile.sample(elapsed: 0, docked: docked, reduceMotion: true))
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tick in
                field(shape, motion: MoriAmbientFieldProfile.sample(
                    elapsed: tick.date.timeIntervalSince(began), docked: docked, reduceMotion: false))
            }
        }
    }

    private func field<S: Shape>(_ shape: S, motion: MoriAmbientFieldProfile) -> some View {
        let angle = Angle.degrees(motion.angleDegrees)
        let dark = scheme == .dark
        let violet = Color(red: 0.68, green: 0.53, blue: 0.86)
        let rose = Color(red: 0.89, green: 0.55, blue: 0.69)
        let amber = Color(red: 0.96, green: 0.66, blue: 0.43)
        let glow = AngularGradient(gradient: Gradient(stops: [
            .init(color: .clear, location: 0),
            .init(color: violet.opacity(0.20), location: 0.08),
            .init(color: violet.opacity(dark ? 0.88 : 0.72), location: 0.22),
            .init(color: rose.opacity(dark ? 0.90 : 0.75), location: 0.40),
            .init(color: amber.opacity(dark ? 0.84 : 0.65), location: 0.56),
            .init(color: amber.opacity(0.18), location: 0.72),
            .init(color: .clear, location: 0.87),
            .init(color: .clear, location: 1)
        ]), center: .center, angle: angle)
        let border = AngularGradient(gradient: Gradient(stops: [
            .init(color: .clear, location: 0),
            .init(color: violet.opacity(0.15), location: 0.10),
            .init(color: violet.opacity(dark ? 0.42 : 0.35), location: 0.23),
            .init(color: rose.opacity(dark ? 0.44 : 0.35), location: 0.40),
            .init(color: amber.opacity(dark ? 0.42 : 0.32), location: 0.57),
            .init(color: .clear, location: 0.81),
            .init(color: .clear, location: 1)
        ]), center: .center, angle: angle)
        let diffusion = AngularGradient(gradient: Gradient(stops: [
            .init(color: .clear, location: 0),
            .init(color: .black.opacity(0.38), location: 0.09),
            .init(color: .black, location: 0.22),
            .init(color: .black, location: 0.58),
            .init(color: .black.opacity(0.36), location: 0.73),
            .init(color: .clear, location: 0.86),
            .init(color: .clear, location: 1)
        ]), center: .center, angle: angle)
        return ZStack {
            shape.stroke(ink.opacity(0.10), lineWidth: 1.5).clipShape(shape)
            ZStack {
                // Broad inward light, not a line with a bright leading bead.
                shape.stroke(glow, lineWidth: docked ? 9.6 : 30)
                    .blur(radius: docked ? 2.2 : 8.0)
                shape.stroke(border, lineWidth: docked ? 3.6 : 5.6)
                    .blur(radius: docked ? 0.6 : 1.4)
            }
            .mask(shape.fill(diffusion))
            .opacity(motion.strength)
        }
    }
}

private struct MoriComposerFocusOutline: View {
    let focused: Bool
    let gripping: Bool
    let accent: Color
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ViewBuilder
    var body: some View {
        Group {
            if #available(iOS 26.0, macOS 26.0, *) { outline(MoriComposerChromeShape.bottom) }
            else { outline(Capsule()) }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: focused)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func outline<S: Shape>(_ shape: S) -> some View {
        let ink = focusIndicatorInk(for: accent, colorScheme: scheme, increased: contrast == .increased)
        return shape.stroke(ink.opacity(gripping && !focused ? 0.60 : 1),
                            lineWidth: focused ? (contrast == .increased ? 6 : 4) : 3.2)
            .clipShape(shape)
            .opacity(focused || gripping ? 1 : 0)
    }
}

private struct MoriDetailSpaceView: View {
    let action: MoriAction
    let accentColor: Color
    let appearance: MoriAppearance
    let l10n: L10n
    let recentFocusMinutes: Double
    let motionIntensity: Double
    let isActive: Bool
    let isFocusActive: Bool
    let isPresented: Bool
    let isClosing: Bool
    let revealProgress: Double
    let portalSource: CGRect
    let portalViewport: CGRect
    let physicalSafeArea: EdgeInsets
    let heroVisible: Bool
    let onHeroFrameReady: () -> Void
    let sessionCount: Int
    let healthSignals: ReadinessSignals?
    let healthAccessRequested: Bool
    let healthNeedsCurrentReading: Bool
    let healthAccessAvailable: Bool
    let healthAccessIssue: Bool
    let healthRequesting: Bool
    let onRequestHealthAccess: () -> Void
    let onDisableHealthAccess: () -> Void
    let healthDisclosureVisible: Bool
    let authorizationPending: Bool
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    @Binding var conversation: [MoriChatMessage]
    let chatPhase: MoriChatPhase
    let energyBand: MoriEnergyBand
    let chatError: String?
    let onInteract: (Int) -> Void
    let onSendMessage: (String) -> Void
    let onSubmitConversation: () -> Bool
    let onCancelConversation: () -> Void
    let historyReady: Bool
    let historyIssue: Bool
    let onRetryHistory: () -> Void
    let onCreateTask: () -> Void
    let onClose: () -> Void

    @Binding var draftMessage: String
    @State private var chatInputFocused = false
    @State private var composerInput = MoriComposerInput()
    @State private var composerIsComposing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.redactionReasons) private var moriRedactionReasons
    @Environment(\.focusWallpaperSample) private var moriWallpaperSample
    @State private var isPreparingHealthCards = false
    @State private var suctionCenter: CGPoint = .zero
    @State private var isAbsorbingHealthCards = false
    @State private var showingConversation = false
    private var healthVisible: Bool { !showingConversation || preparingMessage }
    @State private var healthCardAbsorptionTask: Task<Void, Never>?
    @State private var pendingDelivery: (id: UUID, draft: String)?
    @Namespace private var composerDockNamespace
    @State private var composerDragVelocity = MoriDragVelocity()
    @State private var composerDragReservedHeight: CGFloat?
    @State private var composerDragStartRect: CGRect?
    @State private var composerGlassFlight: MoriSingleGlassFlight?
    @State private var measuredComposerRowHeight: CGFloat = 60
    @State private var composerGestureEpoch = UUID()
    @State private var composerFlightHitDragging = false
    @State private var composerDockSide: MoriComposerDockSide?
    @State private var composerDockFraction: CGFloat = 0.7
    @State private var composerDockViewport = CGSize.zero
    @State private var composerDrag = CGSize.zero
    @State private var composerGripActive = false
    @State private var composerDockSettling = false
    @State private var composerHandoffInFlight = false
    @State private var composerDockSettleTask: Task<Void, Never>?
    @State private var composerMarginAtEdge = false
    @GestureState private var composerDockGestureActive = false
    @State private var healthScrollRequest = 0
    @State private var moriHeaderHeight: CGFloat = 136
    @State private var measuredComposerHeight: CGFloat = 104
    @Environment(\.horizontalSizeClass) private var moriHorizontalSizeClass
    @Environment(\.dynamicTypeSize) private var moriTextSize
    @ScaledMetric(relativeTo: .title3) private var moriMetricValueSize: CGFloat = 19
    private var moriGrid: FocusVisualGrid {
        FocusVisualGrid.resolve(width: composerDockViewport.width, regular: moriHorizontalSizeClass == .regular)
    }
    // Reading content margins change only after the actual glass handoff.
    // Measure the real bottom control separately, never a collapsing copy.
    private var moriComposerHeight: CGFloat {
        if let reserved = composerDragReservedHeight, composerGripActive || composerDockSettling { return reserved }
        if composerDockSide != nil { return composerMarginAtEdge ? 0 : measuredComposerHeight }
        return measuredComposerHeight
    }
    private var moriViewportLayout: FocusMoriViewportGeometry {
        FocusMoriViewportGeometry.resolve(viewport: composerDockViewport,
            headerHeight: moriHeaderHeight, bottomHeight: moriComposerHeight,
            keyboardFocused: displayedChrome.keyboardFocused)
    }
    private var composerVisualWidth: CGFloat { moriGrid.visibleWidth(in: composerDockViewport.width) }
    private var composerDragPose: MoriComposerDragPose {
        if composerGripActive { return dockGeometry.pose(composerDrag, contentWidth: composerVisualWidth) }
        return .rest
    }
    @State private var moriScrollCoverage = FocusScrollEdgeCoverage()
    // Only outside the real foreground controls: the status safe region
    // and the eight-point gap below the resting glass plus the home inset.
    private var moriExteriorFrost: FocusPhysicalEdgeFrost {
        FocusPhysicalEdgeFrost.resolve(topSafe: physicalSafeArea.top, bottomSafe: physicalSafeArea.bottom,
            keyboardFocused: displayedChrome.keyboardFocused,
            bottomControl: composerDockSide == nil && displayedChrome.expanded,
            outsideGap: displayedChrome.expanded ? 8 : 0)
    }
    private var liveChrome: Bool { isPresented && !isClosing }

    /// Retain only the last real layout flags while the native wave exits.
    /// This is not a bitmap, alternate view, fake request, or frozen message.
    private struct ChromePresentation: Equatable {
        let expanded: Bool
        let keyboardFocused: Bool
        let busy: Bool
        let phase: MoriChatPhase
        let sendEnabled: Bool
    }
    @State private var lastLiveChrome: ChromePresentation?
    private var currentChrome: ChromePresentation {
        ChromePresentation(expanded: composerExpanded, keyboardFocused: chatInputFocused,
                           busy: chatBusy, phase: chatPhase, sendEnabled: canSubmitDraft)
    }
    private var displayedChrome: ChromePresentation {
        liveChrome ? currentChrome : (lastLiveChrome ?? currentChrome)
    }

    private var preparingMessage: Bool {
        isPreparingHealthCards || isAbsorbingHealthCards
    }

    private var chatBusy: Bool {
        preparingMessage || chatPhase == .thinking || chatPhase == .responding
    }

    private var editorAvailable: Bool {
        liveChrome && composerExpanded && !composerGripActive && !composerDockSettling && !preparingMessage
    }

    private var canSubmitDraft: Bool {
        editorAvailable && historyReady && !chatBusy && !authorizationPending && !composerIsComposing &&
            MoriAIService.canSend(draftMessage)
    }

    private var draftTooLong: Bool {
        draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).utf16.count > MoriAIService.maximumMessageUnits
    }

    // Real scrolling content occupies the full keyboard-safe viewport.
    // Measured margins reserve the resting positions of the sharp controls.
    // The content itself never receives an opacity mask at the edges.
    private var moriChromeHeader: some View {
        ZStack(alignment: .top) {
            moriHero.padding(.top, 4)
            HStack(spacing: 0) {
                // A health-only first presentation with no history has no
                // second destination. Do not show a button that only scrolls
                // the already visible health cards. Button placement is
                // independent, so a later real history does not shift the orb.
                if FocusMoriHistoryControl.isVisible(hasHistory: !conversation.isEmpty, showingConversation: showingConversation) {
                    Button {
                        dismissComposerKeyboard()
                        if composerDockSide != nil { restoreComposerFromEdge() }
                        showingConversation.toggle()
                        healthScrollRequest += 1
                    } label: {
                        Image(systemName: showingConversation ? "heart.text.square" : "bubble.left.and.bubble.right")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(.primary)
                            .frame(width: 18, height: 18)
                        .contentShape(Circle())
                    }
                    .modifier(FocusNativeCircularButtonStyle(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme))
                    .disabled(chatBusy)
                    .accessibilityLabel(showingConversation
                        ? localized(zh: "健康数据", en: "Health metrics", ko: "건강 데이터", ja: "健康データ", ru: "Данные здоровья")
                        : localized(zh: "对话记录", en: "Conversation history", ko: "대화 기록", ja: "会話履歴", ru: "История диалога"))
                    .accessibilityIdentifier(showingConversation ? "mori.health.show" : "mori.history.show")
                    .modifier(MoriLiveChromeReveal(settled: liveChrome, progress: revealProgress, start: 0.23, end: 0.69, travel: 5))
                }
                Spacer(minLength: 0)
                if isPresented && !isClosing {
                    MoriCloseControl(l10n: l10n, useLiquidGlass: useLiquidGlass, colorScheme: colorScheme) {
                        // This control lives in the same focus/keyboard
                        // hierarchy as the field, not in an outer host.
                        dismissComposerKeyboard()
                        onClose()
                    }
                }
            }
            .equalChromeInsets(moriGrid.horizontalMargin, column: moriGrid.contentMaxWidth)
        }
    }

    private var moriChromeFrostVisible: Bool {
        !preparingMessage
    }

    private var moriNativeFrost: Bool {
        focusUsesNativeScrollFrost(wallpaper: moriWallpaperSample)
    }

    var body: some View {
        ZStack {
            conversationStage
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Stable real viewport, bounded between the actual measured
                // sharp orb/header and the actual keyboard-safe control.
                // The health-only suction has a narrowly scoped overflow
                // permission inside conversationStage, not ordinary chat.
                .focusReservedVerticalChrome(top: moriViewportLayout.top,
                    bottom: moriViewportLayout.bottom, native: moriNativeFrost)
                .modifier(MoriComponentReveal(progress: revealProgress, start: 0.22, end: 0.82, travel: 13))
            // Frost overlays actual moving messages, but temporarily removes
            // itself for the uninterrupted health-card suction trajectory.
            // Extend the material itself under the status/home safe areas,
            // not the foreground controls. Otherwise its opaque edge starts
            // exactly below the status bar and reads as a hard horizontal cut.
            if !moriNativeFrost && (moriScrollCoverage.showsTopMaterial || moriWallpaperSample != nil) && moriExteriorFrost.top > 0 {
                FocusFloatingChromeFrost(top: true, coverage: moriScrollCoverage.top)
                    .frame(height: moriExteriorFrost.top)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .ignoresSafeArea(.container, edges: .top)
                    .opacity(moriChromeFrostVisible ? 1 : 0)
                    .modifier(MoriComponentReveal(progress: revealProgress, start: 0.32, end: 0.90, travel: 0))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            if !moriNativeFrost && (moriScrollCoverage.showsBottomMaterial || moriWallpaperSample != nil) && moriExteriorFrost.bottom > 0 {
                FocusFloatingChromeFrost(top: false, coverage: moriScrollCoverage.bottom)
                    .frame(height: moriExteriorFrost.bottom)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .ignoresSafeArea(.container, edges: .bottom)
                    .opacity(moriChromeFrostVisible ? 1 : 0)
                    .modifier(MoriComponentReveal(progress: revealProgress, start: 0.32, end: 0.90, travel: 0))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            moriChromeHeader
                .background {
                    GeometryReader { measure in
                        Color.clear
                            .onAppear { moriHeaderHeight = measure.size.height }
                            .onChange(of: measure.size.height) { _, height in moriHeaderHeight = height }
                    }
                }
        }
        // Preserve edge-back except where the foremost composer owns its hit target.
        .overlay(alignment: .leading) {
            Color.clear
                .frame(width: MoriComposerDockGeometry.edgeBackWidth)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 26, coordinateSpace: .local)
                        .onEnded { value in
                            let dx = value.translation.width
                            let dy = value.translation.height
                            guard dx > 72, dx > abs(dy) * 1.35 else { return }
                            onClose()
                        }
                )
                .allowsHitTesting(liveChrome)
                .accessibilityHidden(true)
        }
        // The enclosing ZStack respects the keyboard safe area. The floating
        // composer moves with that boundary while content can scroll below it.
        .overlay {
            composerChromeOverlay
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { composerDockViewport = $0 }
        .onChange(of: composerDockViewport) { _, _ in recoverComposerDockIfNeeded() }
        .onChange(of: dockGeometry.hasRoom) { _, _ in recoverComposerDockIfNeeded() }
        .onChange(of: composerDockGestureActive) { _, active in
            if !active && composerGripActive {
                let episode = composerGestureEpoch
                // SwiftUI can reset a GestureState just before onEnded.
                // Let the true release choose its target first.
                Task { @MainActor in
                    await Task.yield()
                    if liveChrome && !composerDockGestureActive && composerGripActive &&
                        composerGestureEpoch == episode { cancelComposerDockDrag() }
                }
            }
        }
        .coordinateSpace(name: "mori-suction-space")
        .onChange(of: currentChrome, initial: true) { _, chrome in
            if liveChrome { lastLiveChrome = chrome }
        }
        .onChange(of: liveChrome) { _, active in
            if active {
                lastLiveChrome = currentChrome
                recoverComposerDockIfNeeded()
            }
        }
        .onChange(of: isClosing) { _, closing in
            if closing { cancelPendingSuction(preservePresentation: true) }
        }
        // isPresented is the renderer's hand-off, not removal. Keep the
        // same health/history page, grip/reading/dock geometry and cards
        // in place until this real detail view actually disappears.
        .onChange(of: chatInputFocused) { _, focused in
            if liveChrome && focused && composerDockSide != nil { restoreComposerFromEdge() }
        }
        .onChange(of: chatBusy) { _, busy in
            if liveChrome && busy && composerDockSide != nil { restoreComposerFromEdge() }
        }
        // The parent owns local persistence even across removal of this
        // detail surface. The health-only initial presentation is unchanged.
        .onDisappear {
            composerDockSettleTask?.cancel()
            composerDockSettleTask = nil
            cancelPendingSuction()
        }
    }

    private func cancelPendingSuction(preservePresentation: Bool = false) {
        healthCardAbsorptionTask?.cancel()
        healthCardAbsorptionTask = nil
        let pending = pendingDelivery
        pendingDelivery = nil
        if let pending, conversation.last?.id == pending.id {
            if draftMessage.isEmpty { draftMessage = pending.draft }
            conversation.removeLast()
        }
        if !preservePresentation {
            isPreparingHealthCards = false
            isAbsorbingHealthCards = false
        }
        dismissComposerKeyboard()
    }

    private var moriHeroHeight: CGFloat {
        FocusMoriViewportGeometry.heroHeight(viewport: composerDockViewport,
            keyboardFocused: displayedChrome.keyboardFocused)
    }

    private var moriHero: some View {
        ZStack {
            FocusBuddyView(
                l10n: l10n,
                action: action,
                motionIntensity: motionIntensity,
                isActive: isActive,
                isFocusActive: isFocusActive,
                // The same physical orb receives the cards. Only a genuine
                // request drives its thinking phase.
                chatPhase: chatPhase,
                energyBand: energyBand,
                appearance: appearance,
                onInteract: onInteract,
                captureTransitionTarget: true,
                onFirstFrameReady: onHeroFrameReady
            )
            .frame(width: moriHeroHeight * (142 / 126), height: moriHeroHeight)
            .accessibilityIdentifier("mori.detail.orb")
            .opacity(heroVisible ? 1 : 0)
            .scaleEffect(reduceMotion ? 1 : (isAbsorbingHealthCards ? 1.035 : 1))
            .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.72), value: isAbsorbingHealthCards)


        }
        .frame(width: moriHeroHeight * (146 / 126), height: moriHeroHeight)
        .background {
            GeometryReader { proxy in
                let frame = proxy.frame(in: .named("mori-suction-space"))
                Color.clear
                    .onAppear { suctionCenter = CGPoint(x: frame.midX, y: frame.midY) }
                    .onChange(of: frame) { _, value in
                        suctionCenter = CGPoint(x: value.midX, y: value.midY)
                    }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 6)
    }

    private var conversationStage: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                Group {
                    if healthVisible {
                        // The real health Grid and its measured geometry
                        // remain eager, including cards below the viewport,
                        // throughout preparation and physical absorption.
                        VStack(spacing: 20) {
                            healthMetricsSection
                                .id("mori-health-top")
                                .transition(.identity)
                                .zIndex(preparingMessage ? 4 : 0)
                            Color.clear.frame(height: 1).id("mori-chat-bottom")
                        }
                    } else {
                        // This mutually exclusive branch is a chat history,
                        // not a second health/scroll/editor surface. Only
                        // materialize message cells near the visible area.
                        LazyVStack(spacing: 20) {
                            conversationMessages
                            conversationStatus
                            taskEditorShortcut
                            Color.clear.frame(height: 1).id("mori-chat-bottom")
                        }
                    }
                }
                .padding(.horizontal, moriGrid.horizontalMargin)
                .padding(.bottom, 18)
                .frame(maxWidth: moriGrid.contentMaxWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
            .scrollDismissesKeyboard(.interactively)
            // The only allowed overflow is the measured health-card
            // trajectory toward the actual orb during a real accepted send.
            .scrollClipDisabled(isAbsorbingHealthCards)
            .scrollDisabled(isAbsorbingHealthCards || composerGripActive || composerDockGestureActive || composerDockSettling)
            .contentMargins(.top, 8, for: .scrollContent)
            .contentMargins(.bottom, 12, for: .scrollContent)
            .modifier(FocusScrollCoverageObserver(enabled: !moriNativeFrost && !isAbsorbingHealthCards && moriChromeFrostVisible,
                onChange: { moriScrollCoverage = $0 }))
            .focusExteriorScrollEdgesOnly(native: moriNativeFrost,
                showsTop: !isAbsorbingHealthCards && moriChromeFrostVisible,
                showsBottom: !isAbsorbingHealthCards && moriChromeFrostVisible &&
                    displayedChrome.expanded && moriViewportLayout.bottom > 0)
            .onAppear { proxy.scrollTo("mori-health-top", anchor: .top) }
            .onChange(of: isPresented) { _, presented in
                if presented { proxy.scrollTo("mori-health-top", anchor: .top) }
            }
            .onChange(of: healthScrollRequest) { _, _ in
                withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86)) {
                    if showingConversation {
                        proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                    } else {
                        proxy.scrollTo("mori-health-top", anchor: .top)
                    }
                }
            }
            .onChange(of: preparingMessage) { _, preparing in
                if liveChrome && !preparing && showingConversation {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.24)) {
                        if let last = conversation.last, last.role == "assistant" {
                            proxy.scrollTo(last.id, anchor: .top)
                        } else {
                            proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                        }
                    }
                }
            }
            .onChange(of: conversation.count) { _, _ in
                guard liveChrome, showingConversation, !preparingMessage else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                    if let last = conversation.last, last.role == "assistant" {
                        // Start long replies at the beginning, not their last
                        // line. The full bubble remains vertically scrollable.
                        proxy.scrollTo(last.id, anchor: .top)
                    } else {
                        proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                    }
                }
            }
            .onChange(of: chatPhase) { _, phase in
                // Real cancellation and failure must immediately release scrolling,
                // the editor and Retry. A fast successful reply can already be
                // ready while the last real tile is still moving.
                if liveChrome && preparingMessage && (phase == .cancelled || phase == .failed) {
                    finishHealthTransfer()
                }
                if liveChrome && phase == .thinking && !preparingMessage && showingConversation {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                        proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                    }
                }
            }
            .onChange(of: chatInputFocused) { _, focused in
                if liveChrome && focused {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                        // An empty conversation has no message to reveal.
                        // Keep health labels below the live orb instead of
                        // automatically dragging them behind the frosted header.
                        if !showingConversation {
                            proxy.scrollTo("mori-health-top", anchor: .top)
                        } else {
                            proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                        }
                    }
                }
            }
            // The measured composer margin reserves the last line without
            // repeatedly yanking the scroll position while the user types.
        }
    }

    private var conversationMessages: some View {
        ForEach(conversation) { message in
            MoriChatBubble(message: message, accentColor: accentColor, colorScheme: colorScheme,
                reduceMotion: reduceMotion, textSize: moriTextSize,
                privacyRedacted: moriRedactionReasons.contains(.privacy))
                .equatable()
                .id(message.id)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.46, dampingFraction: 0.82), value: conversation.count)
    }

    @ViewBuilder
    private var conversationStatus: some View {
        let phase = displayedChrome.phase
        if !displayedChrome.busy && (chatError != nil || (phase == .cancelled && conversation.last?.role == "user") ||
                                  (phase == .idle && conversation.last?.role == "user")) {
            // A restored unfinished exchange is not proof that the user
            // cancelled it; distinguish the real cancellation state.
            let retryMessage = phase == .cancelled ? localized(
                zh: "这次回复已取消，可以重新尝试。", en: "This reply was cancelled. You can try again.",
                ko: "답변이 취소되었습니다. 다시 시도할 수 있습니다.", ja: "返信はキャンセルされました。再試行できます。",
                ru: "Ответ отменён. Вы можете повторить попытку."
            ) : localized(
                zh: "这条消息还没有回复，可以重新尝试。", en: "This message has no reply yet. You can try again.",
                ko: "아직 답변이 없습니다. 다시 시도할 수 있습니다.", ja: "このメッセージにはまだ返信がありません。再試行できます。",
                ru: "На это сообщение пока нет ответа. Вы можете повторить попытку."
            )
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(chatError ?? retryMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: retryLastMessage) {
                    Text(localized(zh: "重试", en: "Retry", ko: "다시 시도", ja: "再試行", ru: "Повторить"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
        }
    }

    private var shouldOfferTaskEditor: Bool {
        guard !displayedChrome.busy, let last = conversation.last(where: { $0.role == "user" }) else { return false }
        return MoriTaskIntent.requestsTaskEditor(last.content)
    }

    @ViewBuilder
    private var taskEditorShortcut: some View {
        if shouldOfferTaskEditor {
            Button(action: onCreateTask) {
                Label(l10n.taskCreateTitle, systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, interactive: true)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func dismissComposerKeyboard() {
        guard let editor = composerInput.editor else {
            chatInputFocused = false
            return
        }
        // UIKit can refuse a resignation. Do not hide the real keyboard action
        // or expose the dock grip while its editor is still first responder.
        if editor.isFirstResponder {
            guard editor.resignFirstResponder(), !editor.isFirstResponder else { return }
            if editor.markedTextRange == nil { draftMessage = editor.text ?? "" }
        }
        composerIsComposing = editor.markedTextRange != nil
        chatInputFocused = editor.isFirstResponder
    }

    private var canHideComposer: Bool {
        liveChrome && !chatInputFocused && !chatBusy && !authorizationPending
    }

    private var composerExpanded: Bool { composerDockSide == nil }

    private var canGuideComposerDock: Bool {
        isActive && canHideComposer && composerExpanded && !healthDisclosureVisible &&
            dockGeometry.hasRoom && !composerGripActive && !composerDockGestureActive && !composerDockSettling
    }

    private var dockingPermitted: Bool {
        canHideComposer && (composerDockSide == nil || composerDockSettling) && dockGeometry.hasRoom &&
            !composerGripActive && !composerIsComposing
    }

    private var composerChromeOverlay: some View {
        let acceptingMeasurement = liveChrome && composerExpanded && composerDockSide == nil &&
            !composerGripActive && !composerDockSettling
        let pose = composerDragPose
        return ZStack(alignment: .bottom) {
            chatComposer
                .onGeometryChange(for: CGFloat?.self) { geometry in
                    // Changing animation frames must not recursively change
                    // scroll margins and geometry of the glass being moved.
                    acceptingMeasurement ? geometry.size.height : nil
                } action: { height in
                    // Becoming eligible after a handoff re-reads a changed viewport.
                    guard let height, height > 0, abs(height - measuredComposerHeight) > 0.5 else { return }
                    var transaction = Transaction(animation: nil)
                    transaction.disablesAnimations = true
                    withTransaction(transaction) { measuredComposerHeight = height }
                }
                .scaleEffect(pose.scale, anchor: .center)
                .offset(pose.offset)
                .modifier(MoriLiveChromeReveal(settled: liveChrome, progress: revealProgress, start: 0.46, end: 0.96, travel: 18))
            composerEdgeOverlay
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        // SwiftUI's GlassEffectContainer can lift a glass background out
        // of its original draw order to composite/morph it. Keep the real
        // UITextView, placeholder, send/stop and keyboard dismiss in a
        // separate foreground tree; only the material is in this container.
        .backgroundPreferenceValue(MoriComposerSurfacePreference.self) { frames in
            composerMaterialLayer(frames)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private var restingGlassRect: CGRect {
        MoriSingleGlassGeometry.rest(viewport: composerDockViewport, width: composerVisualWidth,
                                    rowHeight: measuredComposerRowHeight)
    }

    private func edgeGlassRect(side: MoriComposerDockSide, fraction: CGFloat) -> CGRect {
        let center = dockGeometry.visualCenter(side: side, fraction: fraction)
        return CGRect(x: center.x - MoriComposerDockGeometry.visualWidth / 2,
                      y: center.y - MoriComposerDockGeometry.visualHeight / 2,
                      width: MoriComposerDockGeometry.visualWidth,
                      height: MoriComposerDockGeometry.visualHeight)
    }

    private func heldGlassRect() -> CGRect {
        let target = dockGeometry.destination(composerDrag).map { edgeGlassRect(side: $0.0, fraction: $0.1) }
        return MoriSingleGlassGeometry.held(start: composerDragStartRect ?? restingGlassRect,
            pose: composerDragPose, destination: target, translationWidth: composerDrag.width,
            threshold: max(62, composerDockViewport.width * 0.20),
            travelLimit: dockGeometry.horizontalLimit, viewport: composerDockViewport)
    }

    private func composerMaterialLayer(_ frames: [MoriComposerSurface: Anchor<CGRect>]) -> some View {
        GeometryReader { geometry in
            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: composerGlassFlight == nil)) { _ in
                // This is the SAME material object in all states. No second
                // conditional glass instance, disappearing matched source,
                // separate preview capsule or native materialize ghost.
                let rect = composerGlassFlight?.sample(at: CACurrentMediaTime())
                    ?? (composerGripActive ? heldGlassRect()
                        : composerDockSide.map { edgeGlassRect(side: $0, fraction: composerDockFraction) }
                        ?? frames[.bottom].map { geometry[$0] } ?? restingGlassRect)
                let edgeAmount = min(1, max(0, (60 - rect.width) / 48))
                let radius = max(1, min(24, min(rect.width, rect.height) / 2))
                MoriComposerGlass(cornerRadius: radius, edgeAmount: edgeAmount,
                                  useLiquidGlass: useLiquidGlass,
                                  colorScheme: colorScheme, namespace: composerDockNamespace)
                    .shadow(color: Color.black.opacity(useLiquidGlass ? 0 : (colorScheme == .dark ? 0.16 : 0.06)),
                            radius: 8, y: 3)
                    .overlay {
                        if !composerGripActive && !composerDockSettling && composerDockSide == nil {
                            MoriComposerFocusOutline(focused: displayedChrome.keyboardFocused,
                                                     gripping: false, accent: accentColor)
                            if canGuideComposerDock && draftMessage.isEmpty {
                                MoriComposerLight(ink: composerInk, docked: false)
                            }
                        } else if composerDockSide != nil && !composerDockSettling &&
                                    isActive && canHideComposer && !healthDisclosureVisible {
                            MoriComposerLight(ink: composerInk, docked: true)
                        }
                    }
                    .frame(width: max(1, rect.width), height: max(1, rect.height))
                    .position(x: rect.midX, y: rect.midY)
                    .opacity(composerDockViewport.width > 0 && composerDockViewport.height > 0 ? 1 : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .adaptiveGlassContainer(useLiquidGlass: useLiquidGlass, spacing: 0)
        }
        .opacity(liveChrome ? 1 : MoriComponentReveal.fraction(progress: revealProgress, start: 0.46, end: 0.96))
    }

    @ViewBuilder
    private var composerEdgeOverlay: some View {
        if composerDockSettling || composerFlightHitDragging {
            // Interruption targets the actual moving glass, not its old
            // or eventual destination. This surface draws nothing.
            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { _ in
                let r = composerGlassFlight?.sample(at: CACurrentMediaTime()) ?? heldGlassRect()
                Color.clear
                    .frame(width: max(44, r.width), height: max(44, r.height))
                    .contentShape(Rectangle())
                    .gesture(composerDockGesture)
                    .onTapGesture {
                        if composerDockSide != nil { restoreComposerFromEdge() }
                    }
                    .position(x: r.midX, y: r.midY)
                    .accessibilityHidden(true)
            }
        } else if let side = composerDockSide {
            composerEdgeButton(side: side)
                .modifier(MoriLiveChromeReveal(settled: liveChrome, progress: revealProgress, start: 0.46, end: 0.96, travel: 0))
                .position(dockGeometry.center(side: side, fraction: composerDockFraction))
        }
    }

    private var dockGeometry: MoriComposerDockGeometry {
        MoriComposerDockGeometry(viewport: composerDockViewport,
            composerHeight: measuredComposerHeight, composerRowHeight: measuredComposerRowHeight,
            headerHeight: moriHeaderHeight)
    }

    /// Keep the actual chrome handoff independent of reading scroll layout
    /// and expensive ambient light. A new gesture may interrupt the same ID.
    private func beginComposerDockSettlement(parked: Bool, from: CGRect, to: CGRect,
                                                velocity: CGSize, handoff: Bool = true) {
        composerDockSettleTask?.cancel()
        composerDockSettleTask = nil
        guard !reduceMotion else {
            composerGlassFlight = nil
            composerDockSettling = false
            composerHandoffInFlight = false
            composerMarginAtEdge = parked
            composerDragReservedHeight = nil
            return
        }
        composerDockSettling = true
        composerHandoffInFlight = handoff
        composerGlassFlight = MoriSingleGlassFlight(from: from, to: to, start: CACurrentMediaTime(),
            initialVelocity: velocity, viewport: composerDockViewport)
        composerDockSettleTask = Task { @MainActor in
            do { try await Task.sleep(for: .seconds(MoriSingleGlassFlight.duration)) } catch { return }
            guard !Task.isCancelled else { return }
            // End on precisely the sampled terminal geometry. Only the
            // real control fades back; the glass already arrived.
            withAnimation(.easeOut(duration: 0.14)) {
                composerDockSettling = false
                composerHandoffInFlight = false
                composerMarginAtEdge = parked
                composerGlassFlight = nil
                composerDragReservedHeight = nil
            }
            composerDockSettleTask = nil
        }
    }

    @discardableResult
    private func beginComposerDrag() -> Bool {
        guard dockingPermitted else { return false }
        let now = CACurrentMediaTime()
        // An interrupted settle starts at the same physical presentation
        // frame, not the old target. No one-frame teleport on reversal.
        composerDragStartRect = composerGlassFlight?.sample(at: now) ?? restingGlassRect
        composerFlightHitDragging = composerDockSettling
        composerDragReservedHeight = moriComposerHeight
        composerDockSettleTask?.cancel()
        composerDockSettleTask = nil
        composerGlassFlight = nil
        composerDockSettling = false
        composerHandoffInFlight = false
        composerMarginAtEdge = false
        composerDockSide = nil
        composerGestureEpoch = UUID()
        composerDrag = .zero
        composerDragVelocity.reset(at: now)
        composerGripActive = true
        HapticCompat.selection()
        return true
    }

    private func updateComposerDrag(_ translation: CGSize) {
        guard composerGripActive else { return }
        composerDrag = translation
        composerDragVelocity.observe(translation, at: CACurrentMediaTime())
    }

    private func cancelComposerDockDrag() {
        guard composerGripActive else { return }
        let start = heldGlassRect()
        let target = restingGlassRect
        beginComposerDockSettlement(parked: false, from: start, to: target, velocity: .zero, handoff: true)
        composerGripActive = false
        composerFlightHitDragging = false
        composerDrag = .zero
        composerDragStartRect = nil
    }

    private func parkComposer(_ translation: CGSize) {
        guard canHideComposer, let destination = dockGeometry.destination(translation) else {
            cancelComposerDockDrag()
            return
        }
        if composerGripActive { updateComposerDrag(translation) }
        let now = CACurrentMediaTime()
        let start = composerGripActive ? heldGlassRect() : restingGlassRect
        let target = edgeGlassRect(side: destination.0, fraction: destination.1)
        let velocity = composerGripActive ? composerDragVelocity.release(at: now) : .zero
        if composerDragReservedHeight == nil { composerDragReservedHeight = moriComposerHeight }
        HapticCompat.selection()
        beginComposerDockSettlement(parked: true, from: start, to: target, velocity: velocity)
        composerGripActive = false
        composerFlightHitDragging = false
        composerDockFraction = destination.1
        composerDockSide = destination.0
        composerDrag = .zero
        composerDragStartRect = nil
    }

    private func finishComposerDrag(_ translation: CGSize) {
        guard composerGripActive else { return }
        updateComposerDrag(translation)
        if dockGeometry.destination(translation) != nil {
            parkComposer(translation)
        } else {
            let now = CACurrentMediaTime()
            let start = heldGlassRect()
            let velocity = composerDragVelocity.release(at: now)
            beginComposerDockSettlement(parked: false, from: start, to: restingGlassRect,
                                        velocity: velocity, handoff: true)
            composerGripActive = false
            composerFlightHitDragging = false
            composerDrag = .zero
            composerDragStartRect = nil
        }
    }

    private func restoreComposerFromEdge() {
        restoreComposerToBottom(userInitiated: true)
    }

    private func recoverComposerDockIfNeeded() {
        let measured = composerDockViewport.width > 0 && composerDockViewport.height > 0
        switch MoriDockRecovery.resolve(live: liveChrome, measured: measured, hasRoom: dockGeometry.hasRoom,
                                        parked: composerDockSide != nil, dragging: composerGripActive) {
        case .none: break
        case .restoreBottom: restoreComposerToBottom(userInitiated: false)
        case .cancelDrag: cancelComposerDockDrag()
        }
    }

    private func restoreComposerToBottom(userInitiated: Bool) {
        guard let side = composerDockSide else { return }
        if userInitiated { HapticCompat.selection() }
        let start = composerGlassFlight?.sample(at: CACurrentMediaTime())
            ?? edgeGlassRect(side: side, fraction: composerDockFraction)
        let target = restingGlassRect
        // Space is reserved before real foreground controls return; moving
        // material cannot cover the latest readable message after landing.
        composerDragReservedHeight = measuredComposerHeight
        composerMarginAtEdge = false
        beginComposerDockSettlement(parked: false, from: start, to: target, velocity: .zero)
        composerGripActive = false
        composerFlightHitDragging = false
        composerDockSide = nil
        composerDrag = .zero
        composerDragStartRect = nil
    }

    /// Padding and empty portions of the real bar share the same drag
    /// path. Native text and buttons above this background have their own
    /// hit targets; the UITextView handles its inactive hold itself.
    private var composerDockGesture: some Gesture {
        LongPressGesture(minimumDuration: 0.36, maximumDistance: 14)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .updating($composerDockGestureActive) { value, state, _ in
                switch value {
                case .first(let pressed): state = pressed
                case .second(let pressed, _): state = pressed
                }
            }
            .onChanged { value in
                if case .second(true, let drag) = value {
                    if !composerGripActive { guard beginComposerDrag() else { return } }
                    if let drag { updateComposerDrag(drag.translation) }
                }
            }
            .onEnded { value in
                guard liveChrome else { return }
                if case .second(true, let drag) = value, let drag {
                    finishComposerDrag(drag.translation)
                } else if composerGripActive { cancelComposerDockDrag() }
            }
    }

    private var composerInk: Color {
        focusIndicatorInk(for: accentColor, colorScheme: colorScheme, increased: false)
    }

    private func composerEdgeButton(side: MoriComposerDockSide) -> some View {
        Button(action: restoreComposerFromEdge) {
            // The single actual material layer draws the full slim capsule.
            // This independent transparent physical hit target is not a
            // second visual line or rounded glass body.
            Color.clear
                .frame(width: MoriComposerDockGeometry.hitWidth,
                       height: MoriComposerDockGeometry.hitHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(localized(zh: "恢复消息输入栏", en: "Restore message field", ko: "입력창 복원", ja: "入力欄を戻す", ru: "Вернуть поле ввода"))
        .accessibilityIdentifier("mori.composer.docked")
    }

    private var chatComposer: some View {
        composerContents
            .fixedSize(horizontal: false, vertical: true)
            .frame(height: displayedChrome.expanded ? nil : 0, alignment: .bottom)
            .opacity(displayedChrome.expanded ? 1 : 0)
            .allowsHitTesting(liveChrome && composerExpanded && (!composerDockSettling || composerHandoffInFlight))
            .accessibilityHidden(!liveChrome || !composerExpanded || composerDockSettling)
            .frame(maxWidth: .infinity)
    }

    private var composerContents: some View {
        let stacked = FocusCompactGeometry.composerStacks(visibleWidth: composerVisualWidth,
            keyboardFocused: displayedChrome.keyboardFocused)
        // AnyLayout moves the SAME native UITextView, never a second editor or
        // a conditional root that would lose first-responder/marked IME text.
        let composerLayout = stacked
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))
        return VStack(spacing: 7) {
            if displayedChrome.expanded && (!historyReady || historyIssue) {
                HStack(spacing: 8) {
                    Text(historyReady ? l10n.moriHistorySaveFailed : l10n.moriHistoryUnavailable)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button(l10n.moriHistoryRetry, action: onRetryHistory)
                        .font(.caption.weight(.semibold))
                        .frame(minWidth: 44, minHeight: 44)
                        .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .opacity(composerHandoffInFlight ? 0 : 1)
                .transition(.identity)
            }
            // No model/mode selector or redundant idle label. Recipient
            // disclosure is available at actual authorization and Settings.
            if draftTooLong && displayedChrome.expanded {
                Text("\(draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).utf16.count) / \(MoriAIService.maximumMessageUnits)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(localized(zh: "消息过长，请缩短后发送", en: "Message too long; shorten it before sending", ko: "메시지가 너무 깁니다", ja: "メッセージが長すぎます", ru: "Сообщение слишком длинное"))
                    .opacity(composerHandoffInFlight ? 0 : 1)
            }
            composerLayout {
                MoriNativeComposer(
                    text: $draftMessage,
                    focused: $chatInputFocused,
                    composing: $composerIsComposing,
                    input: composerInput,
                    available: editorAvailable,
                    dockAllowed: dockingPermitted,
                    dockDragging: composerGripActive,
                    dockLeftLabel: localized(zh: "停靠到屏幕左侧", en: "Dock to left edge", ko: "왼쪽에 고정", ja: "左端へ移動", ru: "Закрепить слева"),
                    dockRightLabel: localized(zh: "停靠到屏幕右侧", en: "Dock to right edge", ko: "오른쪽에 고정", ja: "右端へ移動", ru: "Закрепить справа"),
                    placeholder: l10n.moriChatPlaceholder,
                    accentColor: accentColor,
                    colorScheme: colorScheme,
                    onSubmit: sendMessage,
                    onDismissKeyboard: dismissComposerKeyboard,
                    keyboardDismissLabel: localized(zh: "收起键盘", en: "Dismiss keyboard", ko: "키보드 닫기", ja: "キーボードを閉じる", ru: "Скрыть клавиатуру"),
                    onDockStart: beginComposerDrag,
                    onDockChange: updateComposerDrag,
                    onDockEnd: finishComposerDrag,
                    onDockCancel: cancelComposerDockDrag,
                    onDockAccessibility: { side in
                        parkComposer(CGSize(width: side == .leading ? -dockGeometry.horizontalLimit : dockGeometry.horizontalLimit, height: 0))
                    }
                )
                .layoutPriority(1)
                .frame(minWidth: 44, maxWidth: .infinity)
                .frame(minHeight: 44)
                .overlay(alignment: .leading) {
                    if draftMessage.isEmpty {
                        Text(l10n.moriChatPlaceholder)
                            .font(.subheadline)
                            .foregroundStyle(colorScheme == .dark ? Color.white.opacity(0.80) : Color.black.opacity(0.72))
                            .lineLimit(1)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }

                HStack(spacing: 10) {
                if displayedChrome.phase == .thinking {
                    // A scroll-disabled health grid or a long history must never
                    // put the only stop control beyond the user's reach.
                    Button(action: onCancelConversation) {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: colorScheme))
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(accentColor))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(localized(zh: "停止回复", en: "Stop reply", ko: "답변 중지",
                                                  ja: "返信を停止", ru: "Остановить ответ"))
                    .accessibilityIdentifier("mori.cancel")
                } else {
                    Button(action: sendMessage) {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: colorScheme))
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(accentColor))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!canSubmitDraft)
                    .opacity(displayedChrome.sendEnabled ? 1 : 0.45)
                    .accessibilityLabel(l10n.moriSendLabel)
                    .accessibilityIdentifier("mori.send")
                }
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            // Real foreground controls wait for the glass to return, rather
            // than appearing in a second place while the material is in flight.
            .opacity(displayedChrome.expanded && !composerHandoffInFlight && !composerGripActive ? 1 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12),
                       value: displayedChrome.expanded && !composerHandoffInFlight && !composerGripActive)
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            // The actual padded row supplies the one native material's
            // geometry; its foreground never enters GlassEffectContainer.
            .background {
                Color.clear.contentShape(Rectangle())
                    .gesture(composerDockGesture)
                    .allowsHitTesting(dockingPermitted || composerGripActive || composerDockGestureActive)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                guard composerExpanded, !composerGripActive, !composerDockSettling,
                      height.isFinite, height > 0 else { return }
                measuredComposerRowHeight = height
            }
            .anchorPreference(key: MoriComposerSurfacePreference.self, value: .bounds) {
                displayedChrome.expanded ? [.bottom: $0] : [:]
            }
        }
        .padding(.horizontal, moriGrid.horizontalMargin)
        .padding(.top, displayedChrome.keyboardFocused || displayedChrome.busy ? 9 : 0)
        .padding(.bottom, 8)
        .frame(maxWidth: moriGrid.contentMaxWidth)
        .frame(maxWidth: .infinity)
    }

    private var healthMetricsSection: some View {
        let metrics = availableHealthMetrics
        func value(_ id: String, fallback: String) -> String {
            metrics.first(where: { $0.id == id })?.value ?? fallback
        }
        func detail(_ id: String) -> String {
            metrics.first(where: { $0.id == id })?.detail ?? localized(
                zh: "等待可用数据", en: "No data yet", ko: "데이터 대기 중", ja: "データ待ち", ru: "Нет данных"
            )
        }

        let cards: [MoriHealthMetric] = [
            MoriHealthMetric(id: "active-energy", title: localized(zh: "活动能量", en: "Activity energy", ko: "활동 에너지", ja: "活動エネルギー", ru: "Энергия активности"),
                value: healthAccessRequested ? value("active-energy", fallback: "— kcal") : "••••",
                detail: healthAccessRequested ? detail("active-energy") : localized(zh: "昨日活动", en: "Yesterday", ko: "어제", ja: "昨日", ru: "Вчера")),
            MoriHealthMetric(id: "resting-heart-rate", title: localized(zh: "心率", en: "Heart", ko: "심박수", ja: "心拍", ru: "Пульс"),
                value: healthAccessRequested ? value("resting-heart-rate", fallback: "— bpm") : "••••",
                detail: healthAccessRequested ? detail("resting-heart-rate") : localized(zh: "静息心率", en: "Resting heart rate", ko: "안정 시 심박수", ja: "安静時心拍数", ru: "Пульс в покое")),
            MoriHealthMetric(id: "sleep", title: localized(zh: "睡眠时长", en: "Sleep time", ko: "수면 시간", ja: "睡眠時間", ru: "Сон"),
                value: healthAccessRequested ? value("sleep", fallback: "— h") : "••••",
                detail: healthAccessRequested ? detail("sleep") : localized(zh: "昨夜睡眠", en: "Last night", ko: "지난밤", ja: "昨夜", ru: "Прошлая ночь")),
            MoriHealthMetric(id: "hrv", title: "HRV",
                value: healthAccessRequested ? value("hrv", fallback: "— ms") : "••••",
                detail: healthAccessRequested ? detail("hrv") : localized(zh: "心率变异性", en: "Heart rate variability", ko: "심박 변이도", ja: "心拍変動", ru: "Вариабельность пульса"))
        ]
        let columns = FocusCompactGeometry.healthColumns(visibleWidth: composerVisualWidth,
            accessibilityText: moriTextSize.isAccessibilitySize)
        let rowStarts = Array(stride(from: 0, to: cards.count, by: columns))

        return VStack(spacing: 10) {
            // A non-lazy Grid measures all real cards, including those below
            // the keyboard viewport; narrow/large-text rows get full width.
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                ForEach(rowStarts, id: \.self) { start in
                    GridRow {
                        ForEach(start..<min(start + columns, cards.count), id: \.self) { index in
                            let metric = cards[index]
                            healthMetricTile(title: metric.title, value: metric.value, detail: metric.detail)
                                .modifier(MoriCardSuctionEffect(absorbing: isAbsorbingHealthCards,
                                    target: suctionCenter, delay: Double(index) * 0.10))
                        }
                    }
                }
            }
            .zIndex(1)
            .accessibilityIdentifier("mori.health.metrics")

            Group {
            if !healthAccessRequested {
                VStack(spacing: 8) {
                    Image(systemName: "lock.heart.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                    Text(healthAccessAvailable ? localized(
                        zh: "授权 Apple 健康后查看数据",
                        en: "Allow Apple Health to view metrics",
                        ko: "Apple 건강 접근 허용", ja: "Apple ヘルスへのアクセスを許可", ru: "Разрешите доступ к Apple Health"
                    ) : localized(
                        zh: "当前设备暂时无法读取 Apple 健康", en: "Apple Health is unavailable on this device",
                        ko: "이 기기에서 Apple 건강을 사용할 수 없습니다", ja: "この端末では Apple ヘルスを利用できません", ru: "Apple Health недоступен на этом устройстве"
                    ))
                    .font(.caption.weight(.semibold))
                    if healthAccessIssue || !healthAccessAvailable {
                        Text(localized(
                            zh: "健康数据访问尚未完成，没有健康数据也可以正常专注。",
                            en: "Health access has not completed. Focus works without health data.",
                            ko: "건강 데이터 접근이 완료되지 않았습니다. 건강 데이터 없이도 집중할 수 있습니다.",
                            ja: "健康データへのアクセスが完了していません。健康データなしでも集中できます。",
                            ru: "Доступ к здоровью не завершён. Фокус работает и без этих данных."
                        ))
                        .font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                    if healthAccessAvailable {
                        Button(action: onRequestHealthAccess) {
                            Text(healthRequesting ? localized(zh: "请求中", en: "Requesting", ko: "요청 중", ja: "リクエスト中", ru: "Запрос") :
                                localized(zh: "授予权限", en: "Grant access", ko: "권한 허용", ja: "アクセスを許可", ru: "Разрешить"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: colorScheme))
                                .padding(.horizontal, 24)
                                .frame(minWidth: 120, minHeight: 44)
                                .background(Capsule().fill(accentColor))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(healthRequesting)
                        .accessibilityIdentifier("mori.health.grant")
                    }
                }
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .background(Color.clear)
            } else if metrics.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "heart.text.square")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                    Text(healthNeedsCurrentReading ? localized(
                        zh: "重新读取当前日期的数据", en: "Refresh for the current day",
                        ko: "오늘의 데이터 다시 읽기", ja: "今日のデータを再取得", ru: "Обновите данные за сегодня"
                    ) : localized(
                        zh: "暂时没有可读取的健康数据",
                        en: "No readable health data yet",
                        ko: "읽을 수 있는 건강 데이터가 없습니다",
                        ja: "読み取れる健康データがありません",
                        ru: "Нет доступных данных о здоровье"
                    ))
                    .font(.caption.weight(.semibold))
                    Text(healthNeedsCurrentReading ? localized(
                        zh: "之前的数据不再代表当前日期或时区。按下方按钮重新读取，不影响你的专注记录。",
                        en: "The previous reading no longer matches the current date or time zone. Check again below; your focus history is unchanged.",
                        ko: "이전 데이터는 현재 날짜 또는 시간대와 일치하지 않습니다. 아래에서 다시 확인하세요. 집중 기록은 그대로 유지됩니다.",
                        ja: "以前のデータは現在の日付または時間帯と一致しません。下から再取得できます。集中の記録は変わりません。",
                        ru: "Прежние данные не соответствуют текущей дате или часовому поясу. Проверьте снова; история фокусировки не изменится."
                    ) : localized(
                        zh: "Apple 健康不会向应用透露你是否拒绝了读取权限。请检查系统设置中的健康数据访问权限；没有健康数据也不影响专注功能。",
                        en: "Apple Health does not tell apps whether read access was denied. Check Zhixu's Health permissions in Settings. Focus features continue to work without health data.",
                        ko: "Apple 건강은 읽기 권한 거부 여부를 앱에 알려주지 않습니다. 설정에서 건강 데이터 접근 권한을 확인하세요. 건강 데이터 없이도 집중 기능은 계속 사용할 수 있습니다.",
                        ja: "Apple ヘルスは読み取りを拒否したかどうかをアプリに知らせません。設定で健康データへのアクセスを確認してください。健康データがなくても集中機能は利用できます。",
                        ru: "Apple Health не сообщает приложениям, был ли отказ в доступе на чтение. Проверьте разрешения в настройках. Функции фокусировки работают и без данных о здоровье."
                    ))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    Button(action: onRequestHealthAccess) {
                        Text(localized(zh: "重新读取", en: "Check again", ko: "다시 확인", ja: "再確認", ru: "Проверить снова"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity)
                .background(Color.clear)
            }

            if healthAccessRequested {
                HStack {
                    Text(localized(zh: "当前健康趋势在本机处理", en: "Current health trends are processed on device", ko: "현재 건강 추세는 기기 내에서 처리", ja: "現在の健康傾向は端末内で処理", ru: "Текущие тенденции здоровья обрабатываются на устройстве"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(action: onDisableHealthAccess) {
                        Text(localized(zh: "停止读取", en: "Stop", ko: "중지", ja: "停止", ru: "Стоп"))
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            }
            .opacity(isAbsorbingHealthCards ? 0 : 1)
            .animation(.easeOut(duration: reduceMotion ? 0.12 : 0.20), value: isAbsorbingHealthCards)
        }
        .padding(.horizontal, 2)
        .allowsHitTesting(!preparingMessage)
        .accessibilityHidden(preparingMessage)
    }

    private var availableHealthMetrics: [MoriHealthMetric] {
        guard let signals = healthSignals else { return [] }
        var metrics: [MoriHealthMetric] = []

        if let value = signals.sleepHours, value > 0 {
            let detail = signals.sleepRatio.map {
                localized(zh: "近 7 日中位数的", en: "of 7-day median", ko: "최근 7일 중앙값 대비", ja: "7日中央値比", ru: "от медианы за 7 дней") + " \(Int(($0 * 100).rounded()))%"
            } ?? localized(zh: "暂无个人基线", en: "Personal baseline unavailable", ko: "개인 기준선 없음", ja: "個人基準値なし", ru: "Нет личной базовой линии")
            metrics.append(MoriHealthMetric(
                id: "sleep",
                title: localized(zh: "昨夜睡眠", en: "Sleep", ko: "수면", ja: "睡眠", ru: "Сон"),
                value: String(format: "%.1f h", value),
                detail: detail
            ))
        }
        if let value = signals.restingHeartRateBPM, value > 0 {
            let detail = signals.rhrDelta.map {
                localized(zh: "较近 7 日中位数", en: "vs 7-day median", ko: "최근 7일 중앙값 대비", ja: "7日中央値との差", ru: "к медиане за 7 дней") + " \(String(format: "%+.0f bpm", $0))"
            } ?? localized(zh: "暂无个人基线", en: "Personal baseline unavailable", ko: "개인 기준선 없음", ja: "個人基準値なし", ru: "Нет личной базовой линии")
            metrics.append(MoriHealthMetric(
                id: "resting-heart-rate",
                title: localized(zh: "静息心率", en: "Resting heart rate", ko: "안정 시 심박수", ja: "安静時心拍数", ru: "Пульс в покое"),
                value: String(format: "%.0f bpm", value),
                detail: detail
            ))
        }
        if let value = signals.hrvMilliseconds, value > 0 {
            let detail = signals.hrvRatio.map {
                localized(zh: "近 7 日中位数的", en: "of 7-day median", ko: "최근 7일 중앙값 대비", ja: "7日中央値比", ru: "от медианы за 7 дней") + " \(Int(($0 * 100).rounded()))%"
            } ?? localized(zh: "暂无个人基线", en: "Personal baseline unavailable", ko: "개인 기준선 없음", ja: "個人基準値なし", ru: "Нет личной базовой линии")
            metrics.append(MoriHealthMetric(
                id: "hrv",
                title: "HRV",
                value: String(format: "%.0f ms", value),
                detail: detail
            ))
        }
        if let value = signals.yesterdayActiveEnergyKcal, value >= 0 {
            let detail = signals.yesterdayLoad.map {
                localized(zh: "近 7 日中位数的", en: "of 7-day median", ko: "최근 7일 중앙값 대비", ja: "7日中央値比", ru: "от медианы за 7 дней") + " \(Int(($0 * 100).rounded()))%"
            } ?? localized(zh: "暂无个人基线", en: "Personal baseline unavailable", ko: "개인 기준선 없음", ja: "個人基準値なし", ru: "Нет личной базовой линии")
            metrics.append(MoriHealthMetric(
                id: "active-energy",
                title: localized(zh: "昨日活动能量", en: "Active energy", ko: "활동 에너지", ja: "アクティブエネルギー", ru: "Активная энергия"),
                value: String(format: "%.0f kcal", value),
                detail: detail
            ))
        }
        return metrics
    }

    @ViewBuilder
    private func healthMetricTile(title: String, value: String, detail: String) -> some View {
        let expandedText = FocusCompactGeometry.healthColumns(visibleWidth: composerVisualWidth,
            accessibilityText: moriTextSize.isAccessibilitySize) == 1
        let tile = VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(expandedText ? nil : 1)
            Text(value)
                .privacySensitive(healthAccessRequested)
                .font(.system(size: moriMetricValueSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : .snappy(duration: 0.38), value: value)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .blur(radius: healthAccessRequested ? 0 : 3)
                .accessibilityHidden(!healthAccessRequested || moriRedactionReasons.contains(.privacy))
            Text(detail)
                .privacySensitive(healthAccessRequested)
                .accessibilityHidden(healthAccessRequested && moriRedactionReasons.contains(.privacy))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(expandedText ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 66, alignment: .leading)
        .padding(12)
        // The cards pass through a masked Metal transition. A resolved
        // neutral content panel remains readable throughout that composition;
        // there is no fake gloss or additional glass layer on every metric.
        tile.focusContentSurface(colorScheme: colorScheme, cornerRadius: 18,
                                 stableCompositing: true)
            .modifier(MoriPortalOptics(progress: revealProgress, source: portalSource, viewport: portalViewport,
                                       transparentTile: true))
    }

    private func localized(zh: String, en: String, ko: String, ja: String, ru: String) -> String {
        switch l10n.lang {
        case .zhHans: return zh
        case .en: return en
        case .ko: return ko
        case .ja: return ja
        case .ru: return ru
        }
    }

    private func sendMessage() {
        // Both Return and the arrow read the live native text. Never send
        // intermediate phonetic input while a candidate is being selected.
        guard editorAvailable, historyReady, !authorizationPending, !chatBusy, let editor = composerInput.editor,
              editor.isUserInteractionEnabled, editor.markedTextRange == nil else { return }
        guard MoriAIService.canSend(editor.text ?? "") else { return }
        // Read the final UIKit value after it has committed any correction,
        // before asking for consent. Never silently send an in-progress IME.
        dismissComposerKeyboard()
        guard !editor.isFirstResponder, editor.markedTextRange == nil else { return }
        let message = (editor.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard MoriAIService.canSend(message) else { return }
        performSend(message)
    }

    @discardableResult
    private func trySubmitConversation() -> Bool {
        guard liveChrome else { return false }
        return onSubmitConversation()
    }

    private func retryLastMessage() {
        guard historyReady, !chatBusy, !authorizationPending, let latest = conversation.last, latest.role == "user" else { return }
        // An explicit retry starts locally again, never silently replaying an
        // old endpoint; restore the exact record on a failed submission.
        if !latest.localOnly {
            conversation[conversation.count - 1] = MoriChatMessage(role: "user", content: latest.content, localOnly: true, id: latest.id)
        }
        if !trySubmitConversation(), conversation.last?.id == latest.id {
            conversation[conversation.count - 1] = latest
        }
    }

    private func performSend(_ message: String) {
        guard liveChrome, historyReady, !chatBusy, !authorizationPending, MoriAIService.canSend(message) else { return }
        let absorbVisibleCards = !showingConversation
        // The consent dialog may outlive the text it originally described.
        guard draftMessage.trimmingCharacters(in: .whitespacesAndNewlines) == message else { return }
        // Every new send starts protected locally; only root's verified
        // capability and consent gate may mark this exact newest message.
        let outgoing = MoriChatMessage(role: "user", content: message, localOnly: true)
        // Failed synchronous submission rolls back the exact draft. Once
        // accepted, closing cancels the AI task without erasing sent history.
        pendingDelivery = (outgoing.id, draftMessage)
        isPreparingHealthCards = absorbVisibleCards
        conversation.append(outgoing)
        draftMessage = ""
        guard pendingDelivery?.id == outgoing.id, conversation.last?.id == outgoing.id,
              trySubmitConversation() else {
            cancelPendingSuction()
            return
        }
        pendingDelivery = nil
        onSendMessage(message)
        showingConversation = true
        healthScrollRequest += absorbVisibleCards ? 0 : 1
        guard absorbVisibleCards else { return }

        // The accepted request is already thinking while the real cards
        // move. Never defer network or local work behind decorative motion.
        healthCardAbsorptionTask?.cancel()
        healthCardAbsorptionTask = Task { @MainActor in
            // Stay at the user's real scroll position. Geometry continues to
            // track the keyboard-safe viewport during the entire trajectory.
            await Task.yield()
            guard !Task.isCancelled, liveChrome, isPreparingHealthCards else { return }
            isAbsorbingHealthCards = true
            isPreparingHealthCards = false
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 220 : 1370))
            guard !Task.isCancelled else { return }
            finishHealthTransfer()
        }
    }

    private func finishHealthTransfer() {
        healthCardAbsorptionTask?.cancel()
        healthCardAbsorptionTask = nil
        isPreparingHealthCards = false
        isAbsorbingHealthCards = false
    }

}

private struct MoriChatBubble: View, Equatable {
    let message: MoriChatMessage
    let accentColor: Color
    let colorScheme: ColorScheme
    let reduceMotion: Bool
    // Include accessibility environment changes in the equatable inputs,
    // even when the native text applies its font from the environment.
    let textSize: DynamicTypeSize
    let privacyRedacted: Bool
    private var isUser: Bool { message.role == "user" }
    private var formattedContent: AttributedString {
        guard !isUser else { return AttributedString(message.content) }
        return MoriMarkdownDisplay.formatted(message.content)
    }
    private var insertion: AnyTransition {
        reduceMotion ? .identity : .move(edge: isUser ? .trailing : .leading).combined(with: .opacity).combined(with: .scale(scale: 0.94))
    }
    var body: some View {
        HStack(alignment: .bottom) {
            if isUser { Spacer(minLength: 52) }
            Text(formattedContent)
                .privacySensitive()
                .accessibilityHidden(privacyRedacted)
                .font(.body)
                .foregroundStyle(Color.primary)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(3)
                .accessibilityIdentifier(isUser ? "mori.user.message" : "mori.assistant.message")
                .padding(.horizontal, 17)
                .padding(.vertical, 13)
                .focusContentSurface(colorScheme: colorScheme, cornerRadius: 22,
                                     tint: isUser ? accentColor : nil)
            if !isUser { Spacer(minLength: 52) }
        }
        .frame(maxWidth: .infinity)
        .transition(reduceMotion ? .identity : .asymmetric(insertion: insertion, removal: .opacity))
    }
}

/// Each real card keeps its own measured center; it never first becomes a
/// scaled pile. The orbit advances toward a single visible singularity and
/// the same scalar drives its tidal strain and wavelength-separated sampling.
private struct MoriCardSuctionEffect: ViewModifier {
    let absorbing: Bool
    let target: CGPoint
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cardFrame: CGRect = .zero

    func body(content: Content) -> some View {
        let cardCenter = cardFrame.isEmpty ? CGPoint.zero : CGPoint(x: cardFrame.midX, y: cardFrame.midY)
        content
            .modifier(MoriCardWarp(progress: absorbing ? 1 : 0, origin: cardCenter, size: cardFrame.size,
                                   target: target, delay: delay, reduceMotion: reduceMotion))
            // Outside the animated offset: track the actual resting layout,
            // including keyboard and viewport movement, never the warped pixels.
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named("mori-suction-space"))
            } action: { frame in
                if !frame.isEmpty { cardFrame = frame }
            }
            .allowsHitTesting(!absorbing)
            .accessibilityHidden(absorbing)
            .zIndex(absorbing ? 8 - delay : 0)
            .animation(reduceMotion
                ? .easeOut(duration: 0.20)
                : .timingCurve(0.42, 0.02, 0.88, 0.93, duration: 1.04).delay(delay), value: absorbing)
    }
}

/// Explicitly interpolate the same physical parameter for the actual tile's
/// center and the Metal inverse map. Transparent overscan is accounted for
/// before sampling; nothing clips the distorted shape back to a rounded tile.
private struct MoriCardWarp: AnimatableModifier {
    var progress: Double
    let origin: CGPoint
    let size: CGSize
    let target: CGPoint
    let delay: Double
    let reduceMotion: Bool

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let p = min(1, max(0, progress))
        let delta = CGVector(dx: origin.x - target.x, dy: origin.y - target.y)
        let radius = max(0.001, hypot(delta.dx, delta.dy))
        let angle = CGFloat((0.75 + delay * 1.4) * p * p + 0.24 * sin(.pi * p))
        let cs = cos(angle), sn = sin(angle)
        let distance = CGFloat(pow(1 - p, 1.12))
        let orbit = CGVector(dx: (delta.dx * cs - delta.dy * sn) * distance,
                             dy: (delta.dx * sn + delta.dy * cs) * distance)
        let inward = CGPoint(x: -(delta.dx * cs - delta.dy * sn) / radius,
                             y: -(delta.dx * sn + delta.dy * cs) / radius)
        let offset = target == .zero || origin == .zero ? CGSize.zero
            : CGSize(width: target.x + orbit.dx - origin.x,
                     height: target.y + orbit.dy - origin.y)
        let active = !reduceMotion && p > 0.001 && p < 0.999 && radius > 0.01 && target != .zero && origin != .zero
        // Padding bounds the complete deformed card, but negative
        // layout padding keeps its measured resting frame unchanged.
        let pad = active ? MoriTidalBounds.padding(size: size, inward: inward, progress: p, delay: delay) : CGSize.zero
        let budget = CGSize(width: max(384, size.width + pad.width + 8),
                            height: max(384, size.height + pad.height + 8))
        return content
            .compositingGroup()
            .padding(.horizontal, pad.width)
            .padding(.vertical, pad.height)
            .layerEffect(ShaderLibrary.default.moriCardSuction(
                .float(Float(p)), .float(Float(delay)), .float2(inward),
                .float2(CGPoint(x: pad.width, y: pad.height)), .boundingRect),
                maxSampleOffset: budget, isEnabled: active)
            .padding(.vertical, -pad.height)
            .padding(.horizontal, -pad.width)
            .offset(reduceMotion || p < 0.001 ? .zero : offset)
            .opacity(reduceMotion ? 1 - p : 1 - max(0, min(1, (p - 0.90) / 0.10)))
    }
}

private struct ReadinessCard: View {
    let snapshot: ReadinessSnapshot?
    let healthReasons: [FocusHealthReadinessReason]?
    let manualLevel: ReadinessLevel?
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let accentColor: Color
    let l10n: L10n
    let onApplySuggestion: (Int) -> Void
    let onUseOriginal: () -> Void
    let onManualSelect: (ReadinessLevel?) -> Void
    @State private var showManualPicker: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.redactionReasons) private var redactionReasons

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text(l10n.readinessCardTitle).font(.headline.weight(.semibold)).foregroundStyle(.primary)
                Spacer()
                if let level = effectiveLevel {
                    Text(l10n.readinessLevelLabel(level))
                        .privacySensitive()
                        .accessibilityHidden(redactionReasons.contains(.privacy))
                        .font(.caption.weight(.semibold)).foregroundStyle(focusContrastForeground(for: levelColor(level), colorScheme: colorScheme))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(levelColor(level)))
                }
            }

            Text(effectiveReason)
                .privacySensitive(effectiveLevel != nil)
                .accessibilityHidden(effectiveLevel != nil && redactionReasons.contains(.privacy))
                .font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let sug = effectiveSuggestion {
                Text(sug).privacySensitive().accessibilityHidden(redactionReasons.contains(.privacy))
                    .font(.subheadline.weight(.medium)).foregroundStyle(.primary)
            }

            adaptiveReadinessActions
            if showManualPicker {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { manualChoices }
                    VStack(alignment: .leading, spacing: 4) { manualChoices }
                }
                .transition(reduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.95, anchor: .top)))
            }
        }
        .padding(18)
        .focusContentSurface(colorScheme: colorScheme, cornerRadius: AppRadius.card)
    }

    private var adaptiveReadinessActions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                planChoices
                Spacer(minLength: 0)
                manualToggle
            }
            VStack(alignment: .leading, spacing: 4) {
                planChoices
                manualToggle
            }
        }
    }

    @ViewBuilder private var planChoices: some View {
        if let mins = effectiveRecommendedMinutes {
            Button { onApplySuggestion(mins) } label: {
                Text(l10n.readinessApplySuggestion).font(.caption.weight(.semibold)).foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: colorScheme))
                    .padding(.horizontal, 13).padding(.vertical, 9)
                    .background(Capsule().fill(accentColor))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }.buttonStyle(SpringCapsuleStyle())
        }
        Button { onUseOriginal() } label: {
            Text(l10n.readinessUseOriginal).font(.caption.weight(.semibold)).foregroundStyle(.primary)
                .padding(.horizontal, 13).padding(.vertical, 9)
                .background(Capsule().fill(Color.primary.opacity(0.10)))
                .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
        }.buttonStyle(SpringCapsuleStyle())
    }

    private var manualToggle: some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.80)) {
                showManualPicker.toggle()
            }
        } label: {
            Image(systemName: "slider.horizontal.3").font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.primary.opacity(0.10)))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(SpringCapsuleStyle(shape: Circle()))
        .accessibilityLabel(l10n.readinessCardTitle)
    }

    @ViewBuilder private var manualChoices: some View {
        ForEach([ReadinessLevel.low, .moderate, .high], id: \.self) { level in
            let selected = manualLevel == level
            Button {
                onManualSelect(level)
                withAnimation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.82)) { showManualPicker = false }
            } label: {
                Text(l10n.readinessLevelLabel(level)).font(.caption.weight(.semibold))
                    .foregroundStyle(selected ? focusContrastForeground(for: accentColor, colorScheme: colorScheme) : Color.primary)
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Capsule().fill(selected ? accentColor : Color.primary.opacity(0.10)))
                    .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
            }.buttonStyle(SpringCapsuleStyle())
        }
        if manualLevel != nil {
            Button {
                onManualSelect(nil)
                withAnimation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.82)) { showManualPicker = false }
            } label: {
                Text(l10n.readinessAuto).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                    .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
            }.buttonStyle(SpringCapsuleStyle())
        }
    }

    private var effectiveLevel: ReadinessLevel? { manualLevel ?? snapshot?.level }
    private var effectiveReason: String {
        if let m = manualLevel { return l10n.readinessManualReason(m) }
        guard snapshot != nil, let healthReasons else { return l10n.readinessNoData }
        return l10n.healthReadinessReason(healthReasons)
    }
    private var effectiveSuggestion: String? {
        if let m = manualLevel { return l10n.readinessSuggestion(for: m) }
        guard let snap = snapshot else { return nil }
        return l10n.readinessSuggestion(for: snap.level)
    }
    private var effectiveRecommendedMinutes: Int? {
        if let m = manualLevel {
            switch m { case .low: return 8; case .moderate: return 25; case .high: return 45 }
        }
        return snapshot?.recommendedFocusMinutes
    }
    private func levelColor(_ level: ReadinessLevel) -> Color {
        switch level { case .low: return .orange; case .moderate: return .blue; case .high: return .green }
    }
}

// MARK: - Action Haptics

private struct ActionHapticsModifier: ViewModifier {
    let mediumTrigger: Int
    let successTrigger: Int
    let warningTrigger: Int
    func body(content: Content) -> some View {
        content
            .compatHapticMedium(mediumTrigger)
            .compatHapticSuccess(successTrigger)
            .compatHapticWarning(warningTrigger)
    }
}

// MARK: - Main View

/// The chart's ideal width is measured from its real, localized SwiftUI
/// subviews. ViewThatFits can therefore choose the ordinary full-width chart
/// when all twelve columns fit, or its existing horizontal scroll otherwise.
/// No scaling of the labels or arbitrary device-size breakpoint hides data.
private struct FocusHourlyColumnsLayout: Layout {
    let labelSize: CGFloat
    let compact: Bool

    private func geometry(available: CGFloat, subviews: Subviews) -> FocusHourlyChartGeometry {
        FocusCompactGeometry.hourlyChartGeometry(available: available,
            measuredWidths: subviews.map { $0.sizeThatFits(.unspecified).width },
            labelSize: labelSize, compact: compact)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let layout = geometry(available: proposal.width ?? 0, subviews: subviews)
        let cell = ProposedViewSize(width: layout.columnWidth, height: nil)
        let height = subviews.map { $0.sizeThatFits(cell).height }.max() ?? 0
        return CGSize(width: layout.width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let layout = geometry(available: bounds.width, subviews: subviews)
        let cell = ProposedViewSize(width: layout.columnWidth, height: nil)
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + layout.centerX(for: index), y: bounds.maxY),
                          anchor: .bottom, proposal: cell)
        }
    }
}

struct ContentView: View {
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.focusVerticalDockEdge) private var focusVerticalDockEdge
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.redactionReasons) private var appRedactionReasons
    @Environment(\.dynamicTypeSize) private var timerTextSize
    @ScaledMetric(relativeTo: .caption) private var calendarDigitSize: CGFloat = 13
    @ScaledMetric(relativeTo: .caption2) private var hourlyAccessibleLabelSize: CGFloat = 10
    @ScaledMetric(relativeTo: .caption2) private var weeklyAccessibleDateSize: CGFloat = 10
    @ScaledMetric(relativeTo: .caption) private var weeklyAccessibleDurationSize: CGFloat = 11

    @AppStorage("zilvzhong.v7.glassAppearance") private var glassAppearanceRaw: String = GlassAppearance.osDefault.rawValue
    @AppStorage("zilvzhong.v7.language") private var languageRaw: String = AppLanguage.zhHans.rawValue
    @AppStorage("zilvzhong.v7.motto") private var customMotto: String = ""
    @AppStorage("zilvzhong.v7.focusMinutes") private var focusMinutes: Int = 25
    @AppStorage("zilvzhong.v7.soundEnabled") private var soundEnabled: Bool = false
    @AppStorage(FocusCompletionReminderPolicy.enabledKey) private var completionReminderEnabled = false
    @StateObject private var completionNotificationManager = FocusCompletionNotificationManager.shared
    @State private var showCompletionReminderIntro = false
    @State private var completionReminderRequestID: UUID?
    @AppStorage("zilvzhong.v7.soundID") private var selectedSoundID: Int = 1007
    @AppStorage("zilvzhong.v7.themeHex") private var themeHex: String = fallbackAccentHex
    @AppStorage("zilvzhong.v7.bgHex") private var bgHex: String = ""
    @AppStorage("zilvzhong.v7.bgImageBlur") private var bgImageBlur: Double = 0
    @AppStorage("zilvzhong.v7.savedBgImagesJSON") private var savedBgImagesJSON: String = "[]"
    @AppStorage("zilvzhong.v7.activeBgImageID") private var activeBgImageID: String = ""
    @State private var damagedRecordSource: String?
    @State private var damagedTaskSource: String?
    @State private var taskBoardReady = false
    @State private var nextTaskRetryAt = Date.distantPast
    @State private var pendingTimerTaskID: UUID?
    @State private var pendingTimerTaskMinutes: Int?
    @State private var timerTaskDurationWork: Task<Void, Never>?
    @State private var ordinaryWheelPublication = FocusIdleWheelPublicationGate()
    @State private var ordinaryWheelPublicationWork: Task<Void, Never>?
    @AppStorage("focusclock.timer.ordinaryMinutes.v1") private var ordinaryFocusMinutes = 0
    @AppStorage("focusclock.timer.ordinaryMode.v1") private var ordinaryFocusModeRaw = ""
    @State private var focusRecordsReady = false
    @State private var recordWarningPresented = false
    @State private var showRecordStorageWarning = false
    @State private var recordRemovalAwaitingSync = false
    @State private var nextRecordRetryAt = Date.distantPast
    // Only a failure of both history and its independent journal blocks
    // completion. Freeze the original event, not a later clock reading.
    @State private var blockedLocalCompletion: FocusWidgetPendingCompletion?
    @State private var pendingIdlePublication: FocusWidgetPendingCompletion?
    // Derived readiness remains app-private. It is never written into the
    // shared widget journal; retain it in-process until local history commits.
    @State private var pendingLocalRecordDetails: [UUID: SessionRecord] = [:]
    @AppStorage("zilvzhong.v7.healthKitEnabled") private var healthKitEnabled: Bool = false
    @AppStorage("focusclock.health.permissionIntroSeen.v1") private var healthPermissionIntroSeen: Bool = false
    @State private var showHealthPermissionIntro: Bool = false
    @State private var healthPermissionRequestID: UUID?
    @State private var healthAccessIssue = false
    @AppStorage("focusclock.mori.offline.v1") private var moriOfflineMode = false
    @AppStorage(MoriAppearance.storageKey) private var moriColorHex: String = ""
    private var moriAppearance: MoriAppearance { MoriAppearance(storedHex: moriColorHex) }
    @AppStorage("focusclock.mori.aiEndpoint.v1") private var moriAIEndpoint: String = ""
    @AppStorage("focusclock.mori.ai.chatConsentEndpoint.v2") private var moriAIConsentedEndpoint: String = ""
    @AppStorage("focusclock.mori.ai.autoRoutingConsentEndpoint.v1") private var moriAutomaticConsentEndpoint: String = ""
    private struct PendingMoriAutoConsent {
        let messageID: UUID?
        let endpoint: String
        let decision: MoriOfflineDecision?
    }
    @State private var pendingMoriAutoConsent: PendingMoriAutoConsent?
    @State private var showMoriAutoConsent = false
    @State private var autoConsentDeclinedThisSession = false
    @AppStorage("zilvzhong.v7.manualReadiness") private var manualReadinessRaw: String = ""
    @AppStorage("zilvzhong.v7.readinessSnapshotJSON") private var readinessSnapshotJSON: String = ""
    @AppStorage("focusclock.mori.individualState.v1") private var moriIndividualStateJSON: String = ""
    @AppStorage("focusclock.mori.quietMode.v1") private var moriQuietMode: Bool = false
    @AppStorage("focusclock.mori.autonomous.v1") private var moriAutonomousEnabled: Bool = true
    @AppStorage("focusclock.timer.hasStartedSession.v1") private var hasStartedSessionBefore: Bool = false
    @AppStorage("focusclock.timer.hasConfiguredInitialDuration.v1") private var hasConfiguredInitialDuration: Bool = false

    @StateObject private var healthKit = HealthKitService()

    @State private var didLoadData: Bool = false
    @State private var dockSelection = FocusDirectDockState(initial: DockTab.timer)
    private var selectedTab: DockTab { dockSelection.active }
    @State private var floatingHeaderHeight: CGFloat = 56
    @State private var floatingDockHeight: CGFloat = 58
    @State private var dockScrollCoverage: [DockTab: FocusScrollEdgeCoverage] = [:]
    @State private var detailScrollCoverage = FocusScrollEdgeCoverage()
    @State private var mode: ClockMode = .countdown
    @State private var activeSessionTaskTitle: String = ""
    @State private var activeSessionColorHex: String = fallbackAccentHex
    @State private var remainingSeconds: Int = 25 * 60
    @State private var elapsedSeconds: Int = 0
    @State private var totalSessionSeconds: Int = 25 * 60
    @State private var targetEndDate: Date? = nil
    @State private var sessionStartDate: Date? = nil
    @State private var accumulatedElapsedSeconds: Int = 0
    @State private var isRunning: Bool = false
    @State private var isPaused: Bool = false
    @State private var isBreakMode: Bool = false
    // Confirmation belongs to this foreground session. There is no race
    // against a timeout while the user is reading the second action.
    @State private var pendingEndSessionID: UUID?
    private var confirmEndInline: Bool {
        pendingEndSessionID != nil && pendingEndSessionID == activeSessionIdentity && (isRunning || isPaused)
    }
    @State private var confirmDeleteBgTask: Task<Void, Never>?
    @State private var photoLoadTask: Task<Void, Never>?
    @State private var bgImportToken: UUID?
    @State private var showDurationWheel: Bool = false
    @State private var wheelHours: Int = 0
    @State private var wheelMinutes: Int = 25
    @State private var isDraggingWheel: Bool = false
    @State private var records: [SessionRecord] = []
    @State private var tasks: [FocusTask] = []
    @State private var selectedTaskID: UUID? = nil
    @State private var activeSessionTaskID: UUID? = nil
    @State private var activeSessionIdentity: UUID? = nil
    private enum StatsRange: String, CaseIterable, Identifiable {
        case day, week, month
        var id: String { rawValue }
    }
    private enum TimelineRoute: Hashable {
        case readiness
    }
    @State private var statsRange: StatsRange = .day
    @State private var statsAnchorDate: Date = Date()
    @State private var selectedStatsDetailDate: Date? = nil
    @State private var timelinePath: [TimelineRoute] = []
    private struct StatsDetailRoute: Identifiable {
        let date: Date
        var id: Date { date }
    }
    @Namespace private var statsDetailNamespace
    @State private var statsDetailRoute: StatsDetailRoute?
    // Keep the source appearance unchanged until the system has completed
    // its actual return to that date (including an interrupted dismissal).
    @State private var pendingStatsSelection: Date?
    private var timelineDetailActive: Bool { statsDetailRoute != nil || pendingStatsSelection != nil || !timelinePath.isEmpty }
    @State private var confirmDeleteBgID: String? = nil
    @State private var bgGalleryReady = false
    @State private var showBgPhotoIssue = false
    @State private var bgPhotoIssueMessage = ""
    @State private var mottoDraft: String = ""
    @State private var mottoJustSaved: Bool = false
    @State private var mottoResetTask: Task<Void, Never>?
    @FocusState private var mottoFocused: Bool
    @FocusState private var endpointFocused: Bool
    @State private var customThemeColor: Color = Color(hex: fallbackAccentHex) ?? .blue
    @State private var customBgColor: Color = Color(hex: "#0E2B52") ?? .blue
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var savedBgImages: [SavedBgImageItem] = []
    @State private var hapticMediumTrigger: Int = 0
    @State private var hapticSuccessTrigger: Int = 0
    @State private var hapticWarningTrigger: Int = 0
    @State private var moriIndividualState = MoriIndividualState()
    // Only runtime state can carry a health-influenced gesture cooldown.
    @State private var moriHealthActionHistory: MoriHealthActionHistory?
    @State private var moriTouchUntil: Date = .distantPast
    @State private var moriClockTick: Int = 0
    @State private var showMoriSpace: Bool = false
    @State private var moriSpaceContentVisible: Bool = false
    @State private var moriConversation: [MoriChatMessage] = []
    @State private var moriHistoryReady = false
    @State private var moriHistoryIssue = false
    @State private var moriPersistedConversation: [MoriChatMessage]? = nil
    @State private var showMoriHistoryClearConfirmation = false
    @State private var moriHistoryClearFailed = false
    @State private var moriHistoryClearResidue = false
    @State private var moriDraftMessage = ""
    @State private var moriChatPhase: MoriChatPhase = .idle
    @State private var moriChatError: String? = nil
    @State private var activeChatRequestID: UUID? = nil
    @State private var activeChatTask: Task<Void, Never>? = nil
    @State private var activeChatRecipient: String? = nil
    @State private var moriSourceFrame: CGRect = .zero
    @State private var moriTargetFrame: CGRect = .zero
    @State private var moriWaveIsActive: Bool = false
    @State private var moriTransitionDirection: MoriSpaceTransitionDirection?
    @State private var moriParticleExpansion: CGFloat = 0
    @State private var moriRevealProgress: Double = 0
    @State private var moriSourceHidden = false
    @State private var moriOverlayVisible = false
    @State private var moriOverlayFrameReady = false
    @State private var moriOverlayEndpointReady = false
    @State private var moriTargetPreparing = false
    @State private var moriTargetFrameReady = false
    @State private var moriSourcePreparing = false
    @State private var moriSourceFrameReady = false
    @State private var taskEditorRequestedFromMori = false
    @State private var moriTransitionTask: Task<Void, Never>?
    @State private var moriCloseWatchdog: Task<Void, Never>?

#if canImport(UIKit)
    // The gallery caches only tiny previews; at most one selected full
    // background is retained. No original PhotosPicker UIImage is cached.
    @State private var bgThumbnailCache: [String: UIImage] = [:]
    @State private var activeBackgroundPhoto: ActiveBackgroundPhoto?
    @State private var bgPhotoLoadGate = FocusBackgroundPhotoLoadGate()
    @State private var bgSelectionTask: Task<Void, Never>?
    @State private var bgThumbnailTask: Task<Void, Never>?
    @State private var bgThumbnailToken: UUID?
#endif

    @Namespace private var modePillNamespace
    @Namespace private var actionMorphNamespace
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var appLanguage: AppLanguage { AppLanguage(rawValue: languageRaw) ?? .zhHans }
    private var l10n: L10n { L10n(lang: appLanguage) }
    private var resolvedMoriAIEndpoint: String {
        let configured = moriAIEndpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        let candidate = configured.isEmpty ? MoriAIService.defaultEndpoint : configured
        return (try? MoriAIService.normalizedChatURL(endpoint: candidate))?.absoluteString ?? candidate
    }
    private var glassAppearance: GlassAppearance {
        guard GlassAppearance.supportsLiquidGlass else { return .frosted }
        return GlassAppearance(rawValue: glassAppearanceRaw) ?? .liquidGlass
    }
    private var useLiquidGlass: Bool { glassAppearance.usesLiquidGlass }
    private var hasActiveBgImage: Bool {
#if canImport(UIKit)
        return !activeBgImageID.isEmpty && activeBackgroundPhoto?.id == activeBgImageID
#else
        return false
#endif
    }
    private var trueSystemColorScheme: ColorScheme {
#if canImport(UIKit)
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive } ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let style = scene?.traitCollection.userInterfaceStyle ?? .unspecified
        if style == .unspecified { return systemColorScheme }
        return style == .dark ? .dark : .light
#else
        return systemColorScheme
#endif
    }
    private var isCustomDarkBackground: Bool {
#if canImport(UIKit)
        if hasActiveBgImage, let isDark = activeBackgroundPhoto?.isDark { return isDark }
#endif
        return !bgHex.isEmpty && Color.isDarkHex(bgHex)
    }
    private var effectiveColorScheme: ColorScheme {
        if hasActiveBgImage { return isCustomDarkBackground ? .dark : .light }
        if bgHex.isEmpty { return trueSystemColorScheme }
        return isCustomDarkBackground ? .dark : .light
    }
    private var accentColor: Color { Color(hex: themeHex) ?? Color(hex: fallbackAccentHex) ?? .blue }
    private var activeColorHexString: String {
        if isRunning || isPaused { return activeSessionColorHex }
        return selectedTask?.colorHex ?? themeHex
    }
    private var currentSessionTitle: String {
        if isBreakMode { return l10n.rest }
        if isRunning || isPaused { return activeSessionTaskTitle.isEmpty ? l10n.focus : activeSessionTaskTitle }
        return selectedTask?.title ?? l10n.focus
    }
    private var displayedSeconds: Int { mode == .countdown ? remainingSeconds : elapsedSeconds }
    private var shouldShowFirstSessionPrompt: Bool {
        mode == .countdown && !hasStartedSessionBefore && !hasConfiguredInitialDuration && selectedTask == nil && records.isEmpty && !isRunning && !isPaused && !isBreakMode
    }
    private var ringProgress: Double {
        if shouldShowFirstSessionPrompt { return 0 }
        if mode == .countdown {
            guard totalSessionSeconds > 0 else { return 0 }
            if !isRunning && !isPaused { return 1.0 }
            return Double(remainingSeconds) / Double(totalSessionSeconds)
        } else { return Double(elapsedSeconds % 3600) / 3600.0 }
    }
    private var selectedTask: FocusTask? { tasks.first { $0.id == selectedTaskID && !$0.isCompleted } }
    private var todayRecords: [SessionRecord] { records.filter { Calendar.current.isDateInToday($0.completedAt) } }
    private var todayTotalSeconds: Int { todayRecords.reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) } }
    private var lifetimeTotalSeconds: Int { records.reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) } }
    private var dailyAverageSeconds: Int {
        guard !records.isEmpty else { return 0 }
        let cal = Calendar.current
        let uniqueDays = Set(records.map { cal.startOfDay(for: $0.completedAt) }).count
        return lifetimeTotalSeconds / max(1, uniqueDays)
    }
    private var filteredStatsRecords: [SessionRecord] {
        var cal = Calendar.current
        cal.locale = currentLocale
        let anchor = statsAnchorDate
        switch statsRange {
        case .day:
            return records.filter { cal.isDate($0.completedAt, inSameDayAs: anchor) }
        case .week:
            guard let interval = cal.dateInterval(of: .weekOfYear, for: anchor) else { return [] }
            return records.filter { $0.completedAt >= interval.start && $0.completedAt < interval.end }
        case .month:
            guard let interval = cal.dateInterval(of: .month, for: anchor) else { return [] }
            return records.filter { $0.completedAt >= interval.start && $0.completedAt < interval.end }
        }
    }

    private var statsWeekDates: [Date] {
        var cal = Calendar.current
        cal.locale = currentLocale
        guard let interval = cal.dateInterval(of: .weekOfYear, for: statsAnchorDate) else { return [] }
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: interval.start) }
    }

    private var statsMonthCalendarCells: [Date?] {
        var cal = Calendar.current
        cal.locale = currentLocale
        guard let interval = cal.dateInterval(of: .month, for: statsAnchorDate),
              let dayRange = cal.range(of: .day, in: .month, for: statsAnchorDate) else { return [] }
        let weekday = cal.component(.weekday, from: interval.start)
        let leadingEmpty = (weekday - cal.firstWeekday + 7) % 7
        let dates = dayRange.compactMap { cal.date(byAdding: .day, value: $0 - 1, to: interval.start) }
        var cells = Array(repeating: nil, count: leadingEmpty) + dates.map { Optional($0) }
        let trailingEmpty = (7 - cells.count % 7) % 7
        cells.append(contentsOf: Array(repeating: nil, count: trailingEmpty))
        return cells
    }

    private func records(on date: Date) -> [SessionRecord] {
        records.filter { Calendar.current.isDate($0.completedAt, inSameDayAs: date) }
            .sorted { $0.completedAt < $1.completedAt }
    }

    private func totalSeconds(on date: Date) -> Int {
        records(on: date).reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) }
    }
    private var statsRangeDateLabel: String {
        var cal = Calendar.current
        cal.locale = currentLocale
        let df = DateFormatter()
        df.locale = currentLocale
        df.calendar = Calendar.current
        switch statsRange {
        case .day:
            df.dateFormat = "yyyy-MM-dd"
            return df.string(from: statsAnchorDate)
        case .week:
            guard let interval = cal.dateInterval(of: .weekOfYear, for: statsAnchorDate) else { return "" }
            df.dateFormat = "MM/dd"
            let endDay = cal.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
            return "\(df.string(from: interval.start))–\(df.string(from: endDay))"
        case .month:
            df.dateFormat = "yyyy-MM"
            return df.string(from: statsAnchorDate)
        }
    }
    private var statsMonthLabel: String {
        let df = DateFormatter()
        df.locale = currentLocale
        df.calendar = Calendar.current
        df.dateFormat = "yyyy-MM"
        return df.string(from: statsAnchorDate)
    }
    private var canShiftStatsForward: Bool {
        var cal = Calendar.current
        cal.locale = currentLocale
        let now = Date()
        switch statsRange {
        case .day: return !cal.isDate(statsAnchorDate, inSameDayAs: now)
        case .week: return !cal.isDate(statsAnchorDate, equalTo: now, toGranularity: .weekOfYear)
        case .month: return !cal.isDate(statsAnchorDate, equalTo: now, toGranularity: .month)
        }
    }
    private func shiftStatsAnchor(_ delta: Int) {
        var cal = Calendar.current
        cal.locale = currentLocale
        let comp: Calendar.Component = statsRange == .day ? .day : (statsRange == .week ? .weekOfYear : .month)
        if let next = cal.date(byAdding: comp, value: delta, to: statsAnchorDate) {
            withAnimation(accessibilityReduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.85)) {
                statsAnchorDate = next
                selectedStatsDetailDate = nil
                timelinePath.removeAll()
                resetStatsDayPresentation()
            }
        }
    }
    private func openStatsDayDetail(_ date: Date) {
        guard !timelineDetailActive else { return }
        let day = Calendar.current.startOfDay(for: date)
        pendingStatsSelection = day
        detailScrollCoverage = FocusScrollEdgeCoverage()
        statsDetailRoute = StatsDetailRoute(date: day)
    }

    private func completeStatsDayDismissal() {
        if let pendingStatsSelection { selectedStatsDetailDate = pendingStatsSelection }
        pendingStatsSelection = nil
        detailScrollCoverage = FocusScrollEdgeCoverage()
    }

    private func resetStatsDayPresentation() {
        pendingStatsSelection = nil
        statsDetailRoute = nil
    }

    private func insightSamples(_ source: [SessionRecord]) -> [FocusInsightSample] {
        source.map { FocusInsightSample(id: $0.id, taskID: $0.taskID, taskTitle: $0.taskTitleSnapshot,
            title: $0.title, colorHex: $0.colorHex, completedAt: $0.completedAt, durationSeconds: $0.durationSeconds) }
    }

    private var monthlyCompletionBins: [FocusCompletionHourBin] {
        FocusInsightsPolicy.monthlyCompletionBins(insightSamples(records), anchor: statsAnchorDate, calendar: .current)
    }
    private var homeHeaderTitle: String {
        let t = customMotto.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? l10n.appTitle : t
    }
    private var primaryActionIcon: String { shouldShowFirstSessionPrompt ? "clock" : ((isRunning || isPaused) ? (isPaused ? "play.fill" : "pause.fill") : "play.fill") }
    private var primaryActionTitle: String {
        if isRunning || isPaused { return isPaused ? l10n.resume : l10n.pause }
        if shouldShowFirstSessionPrompt { return l10n.firstSessionActionTitle }
        if isBreakMode { return l10n.startBreak }
        return mode == .countdown ? l10n.startFocus : l10n.startStopwatch
    }
    private var effectivePreferredColorScheme: ColorScheme? {
        if bgHex.isEmpty && !hasActiveBgImage { return nil }
        return effectiveColorScheme
    }
    private var currentLocale: Locale { Locale(identifier: appLanguage.localeIdentifier) }
    private var manualReadiness: ReadinessLevel? { ReadinessLevel(rawValue: manualReadinessRaw) }

    private var moriEnergyPoseLevel: ReadinessLevel {
        _ = moriClockTick
        switch MoriBehaviorEngine.energyBand(for: moriPresentationState) {
        case .low: return .low
        case .balanced: return .moderate
        case .high: return .high
        }
    }

    // A previously saved estimate is not current evidence. A partial
    // refreshed sample set must never resurrect an older readiness score.
    private var liveHealthReadiness: ReadinessSnapshot? {
        guard healthKitEnabled, healthKit.hasRequestedAuthorization,
              healthKit.latestSignals?.hasEnoughForReadiness == true else { return nil }
        return healthKit.snapshot
    }

    private var moriUserSignals: MoriUserSignals {
        let now = Date()
        let recent = records.filter {
            MoriOfflineContext.isRecentSession(completedAt: $0.completedAt, durationSeconds: $0.durationSeconds, now: now)
        }
        let recentTen = records.filter {
            MoriOfflineContext.isObservedSession(completedAt: $0.completedAt, durationSeconds: $0.durationSeconds, now: now)
        }.sorted { $0.completedAt > $1.completedAt }.prefix(10)
        let knownInterruptions = recentTen.filter { $0.wasInterrupted != nil }
        let interruptionRate = knownInterruptions.isEmpty ? nil : Double(knownInterruptions.filter { $0.wasInterrupted == true }.count) / Double(knownInterruptions.count)
        let focusPhase: MoriUserSignals.FocusPhase = isRunning ? .focusing : (isPaused ? .paused : .inactive)
        let currentTaskID = activeSessionTaskID ?? selectedTaskID
        let currentTask = currentTaskID.flatMap { id in tasks.first { $0.id == id } }
        return MoriUserSignals(
            focusPhase: focusPhase,
            recentFocusMinutes: recent.isEmpty ? nil : Double(recent.reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) }) / 60.0,
            recentInterruptionRate: interruptionRate,
            currentTaskCategory: currentTask?.category,
            currentTaskLoad: currentTask?.cognitiveLoad.rawValue,
            plannedFocusMinutes: mode == .countdown ? Double(currentTask?.estimatedMinutes ?? max(1, totalSessionSeconds / 60)) : nil,
            readiness: moriCurrentReadiness
        )
    }

    private var moriCurrentReadiness: MoriUserSignals.MoriReadiness? {
        let manual = manualReadiness
        guard let level = manual ?? liveHealthReadiness?.level else { return nil }
        let healthCoverage = manual == nil && healthKitEnabled && healthKit.hasReadableData ? (healthKit.latestSignals.map { signals in
            (signals.sleepRatio == nil ? 0.0 : 0.45)
            + (signals.rhrDelta == nil ? 0.0 : 0.25)
            + (signals.hrvRatio == nil ? 0.0 : 0.15)
            + (signals.yesterdayLoad == nil ? 0.0 : 0.15)
        } ?? 0) : 0
        let confidence = manual != nil ? 0.35 : (healthCoverage > 0 ? healthCoverage : 0.55)
        let mapped: MoriUserSignals.MoriReadiness.Level
        switch level {
        case .low: mapped = .low
        case .moderate: mapped = .moderate
        case .high: mapped = .high
        }
        return .init(level: mapped, confidence: confidence,
                     source: manual != nil ? "manual" : FocusHealthMemoryPolicy.healthSource)
    }

    private var moriPresentationState: MoriIndividualState {
        let current = moriCurrentReadiness
        return FocusHealthMemoryPolicy.presentation(base: moriIndividualState,
            readiness: current, readingAt: liveHealthReadiness?.generatedAt,
            motion: moriHealthActionHistory)
    }

    private var moriBehaviorEvaluation: (frame: MoriBehaviorFrame, observation: MoriHealthActionObservation) {
        _ = moriClockTick
        let now = Date()
        var user = moriUserSignals
        let healthReadingAt = FocusHealthMemoryPolicy.isHealthDerived(user.readiness) ? liveHealthReadiness?.generatedAt : nil
        // A scope may expire between computing signals and the frame.
        // Drop that source instead of recording a misleading action.
        if FocusHealthMemoryPolicy.isHealthDerived(user.readiness) && healthReadingAt == nil { user.readiness = nil }
        let healthInfluenced = FocusHealthMemoryPolicy.isHealthDerived(user.readiness)
        let display = FocusHealthMemoryPolicy.presentation(base: moriIndividualState,
            readiness: user.readiness, readingAt: healthReadingAt,
            motion: moriHealthActionHistory, at: now)
        let frame = MoriBehaviorEngine.makeFrame(
            user: user,
            individual: display,
            context: MoriBehaviorContext(
                isAppVisible: scenePhase == .active,
                isFocusActive: isRunning && !isBreakMode,
                isBreakActive: isBreakMode,
                isQuietModeEnabled: moriQuietMode,
                allowsProactiveBehavior: moriAutonomousEnabled,
                reduceMotion: accessibilityReduceMotion,
                userDidInteract: now < moriTouchUntil,
                now: now
            )
        )
        return (frame, .init(action: frame.action, healthInfluenced: healthInfluenced))
    }

    private var moriBehaviorFrame: MoriBehaviorFrame { moriBehaviorEvaluation.frame }
    private var moriActionObservation: MoriHealthActionObservation { moriBehaviorEvaluation.observation }

    private func applyMoriEvent(_ event: MoriBehaviorEvent) {
        let updated = FocusHealthMemoryPolicy.persistentEvent(event, in: moriIndividualState)
        guard updated != moriIndividualState else { return }
        moriIndividualState = updated
        persistMoriState()
    }

    private func persistMoriState() {
        guard let data = try? JSONEncoder().encode(moriIndividualState),
              let json = String(data: data, encoding: .utf8) else { return }
        moriIndividualStateJSON = json
    }

    private func recordMoriAction(_ observation: MoriHealthActionObservation) {
        let healthInfluenced = FocusHealthMemoryPolicy.isHealthDerived(moriCurrentReadiness)
        if observation.healthInfluenced {
            // Never persist a health-influenced animation, even if the
            // permission or day changed before its observer ran.
            guard healthInfluenced else { return }
            if let next = FocusHealthMemoryPolicy.recordHealthMotion(observation.action, in: moriPresentationState) {
                moriHealthActionHistory = next
            }
            return
        }
        guard FocusHealthMemoryPolicy.mayPersistAction(observation, currentHealthInfluence: healthInfluenced) else { return }
        let updated = MoriBehaviorEngine.recording(observation.action, in: moriIndividualState)
        guard updated != moriIndividualState else { return }
        moriIndividualState = updated
        persistMoriState()
    }

    private func interactWithMori() {
        applyMoriEvent(.userInteraction)
        moriTouchUntil = Date().addingTimeInterval(1.4)
    }

    // The active app, never a temporary presentation or a widget intent,
    // owns the local conversation. A failed read must not overwrite data.
    private func loadMoriHistoryIfNeeded() {
        guard scenePhase == .active else { return }
        // v1 disclosure did not cover the actual network recipient/metadata.
        // Retiring it causes a new explicit prompt only on a requested send.
        UserDefaults.standard.removeObject(forKey: "focusclock.mori.ai.chatConsentEndpoint.v1")
        if moriHistoryReady {
            if moriHistoryIssue { _ = persistMoriHistory() }
            return
        }
        do {
            let saved = try MoriConversationStore.live().load()
            moriPersistedConversation = saved
            moriConversation = saved
            moriHistoryReady = true
            moriHistoryIssue = false
        } catch {
            moriHistoryIssue = true
        }
    }

    @discardableResult
    private func persistMoriHistory() -> Bool {
        guard moriHistoryReady else { return false }
        if moriPersistedConversation == moriConversation && !moriHistoryIssue { return true }
        do {
            try MoriConversationStore.live().save(moriConversation)
            moriPersistedConversation = moriConversation
            moriHistoryIssue = false
            return true
        } catch {
            // Retain the in-memory content; retry without substituting an
            // empty history or dropping the older canonical file.
            moriHistoryIssue = true
            return false
        }
    }

    private func onlineMoriRequestPermitted(for recipient: String?) -> Bool {
        MoriAutomaticRoutingPolicy.permitsOnline(localOnly: moriOfflineMode,
            recipient: recipient, configuredEndpoint: resolvedMoriAIEndpoint,
            consentedEndpoint: moriAIConsentedEndpoint, automaticConsentEndpoint: moriAutomaticConsentEndpoint)
    }

    private func invalidateActiveOnlineMoriRequest() {
        guard activeChatRecipient != nil else { return }
        // Invalidate first: a request finishing just as a setting changes
        // must not append to a different recipient's or local conversation.
        let task = activeChatTask
        activeChatRequestID = nil
        activeChatTask = nil
        activeChatRecipient = nil
        moriChatPhase = moriChatPhase == .thinking ? .cancelled : .idle
        task?.cancel()
    }

    private func cancelIncompatibleOnlineMoriRequest() {
        guard let recipient = activeChatRecipient, !onlineMoriRequestPermitted(for: recipient) else { return }
        invalidateActiveOnlineMoriRequest()
    }

    private func revokeMoriAIConsent() {
        moriAutomaticConsentEndpoint = ""
        moriAIConsentedEndpoint = ""
        moriOfflineMode = true
        UserDefaults.standard.removeObject(forKey: "focusclock.mori.ai.chatConsentEndpoint.v1")
        // A prior service may already have received the request; only
        // future sending and the local in-flight result can be stopped.
        invalidateActiveOnlineMoriRequest()
    }

    private func clearConfirmedMoriHistory() {
        // Only the confirmed action in the active Settings page reaches
        // this function, even if a frozen Dock layer remains on screen.
        guard scenePhase == .active, selectedTab == .settings, !showMoriSpace, !moriWaveIsActive else { return }
        do {
            let cleared = try MoriConversationStore.live().clear()
            // The device-local empty record has been committed, even if
            // final staging cleanup is separately unconfirmed. A late
            // asynchronous reply must never resurrect cleared content.
            let task = activeChatTask
            activeChatRequestID = nil
            activeChatTask = nil
            activeChatRecipient = nil
            task?.cancel()
            pendingMoriAutoConsent = nil
            showMoriAutoConsent = false
            moriPersistedConversation = []
            moriConversation = []
            moriDraftMessage = ""
            moriChatPhase = .idle
            moriChatError = nil
            moriHistoryReady = true
            moriHistoryIssue = false
            moriHistoryClearFailed = false
            moriHistoryClearResidue = cleared == .cleanupUnconfirmed
        } catch {
            // Keep the current records and draft when the actual clear
            // could not commit. The user can explicitly try again.
            moriHistoryClearFailed = true
            moriHistoryIssue = true
        }
    }

    private func requestMoriAutomaticConsentFromSettings() {
        guard let endpoint = try? MoriAIService.normalizedChatURL(endpoint: resolvedMoriAIEndpoint).absoluteString else { return }
        pendingMoriAutoConsent = PendingMoriAutoConsent(messageID: nil, endpoint: endpoint, decision: nil)
        showMoriAutoConsent = true
    }

    private func finishPendingMoriAutoConsent(decline: Bool) {
        guard let pending = pendingMoriAutoConsent else { return }
        pendingMoriAutoConsent = nil
        showMoriAutoConsent = false
        autoConsentDeclinedThisSession = true
        if decline { revokeMoriAIConsent() }
        if let id = pending.messageID, let decision = pending.decision,
           moriHistoryReady, moriConversation.last?.id == id, moriConversation.last?.role == "user",
           moriConversation.last?.localOnly == true, activeChatRequestID == nil {
            moriConversation.append(MoriChatMessage(role: "assistant", content: decision.text, localOnly: true))
            _ = persistMoriHistory()
            moriChatPhase = .idle
        }
    }

    private func grantMoriAutomaticConsent() {
        guard let pending = pendingMoriAutoConsent,
              pending.endpoint == resolvedMoriAIEndpoint,
              (try? MoriAIService.normalizedChatURL(endpoint: pending.endpoint).absoluteString) == pending.endpoint else {
            finishPendingMoriAutoConsent(decline: false); return
        }
        pendingMoriAutoConsent = nil
        showMoriAutoConsent = false
        // Explicit new scope for this actual recipient, never migration of
        // an earlier manual model choice.
        moriAIConsentedEndpoint = pending.endpoint
        moriAutomaticConsentEndpoint = pending.endpoint
        moriOfflineMode = false
        autoConsentDeclinedThisSession = false
        if let id = pending.messageID, let decision = pending.decision,
           moriConversation.last?.id == id, moriConversation.last?.localOnly == true {
            _ = submitMoriConversation(preparedDecision: decision)
        }
    }

    private func submitMoriConversation(preparedDecision: MoriOfflineDecision? = nil) -> Bool {
        let endpoint = resolvedMoriAIEndpoint
        guard showMoriSpace, moriSpaceContentVisible, moriTransitionDirection != .closing,
              moriHistoryReady, !showMoriAutoConsent, moriChatPhase != .thinking,
              let latest = moriConversation.last, latest.role == "user", latest.localOnly else { return false }
        guard persistMoriHistory() else { return false }
        activeChatTask?.cancel()
        let requestID = UUID()
        activeChatRequestID = requestID
        moriChatError = nil
        moriChatPhase = .thinking
        let requestMessages = moriConversation
        activeChatRecipient = nil
        let now = Date()
        let recent = records.filter {
            MoriOfflineContext.isRecentSession(completedAt: $0.completedAt, durationSeconds: $0.durationSeconds, now: now)
        }
        let offlineContext = MoriOfflineContext(sessionCount: recent.count,
            totalMinutes: recent.reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) } / 60,
            interruptions: recent.filter { $0.wasInterrupted == true }.count,
            pendingTasks: tasks.filter { !$0.isCompleted }.count,
            knownInterruptionSessions: recent.filter { $0.wasInterrupted != nil }.count)
        let preferredLanguage = l10n.lang.rawValue
        let previousLocalReply = requestMessages.dropLast().last.flatMap {
            $0.role == "assistant" && $0.localOnly ? $0.content : nil
        }
        activeChatTask = Task { @MainActor in
            var isLocal = true
            do {
                guard !Task.isCancelled, activeChatRequestID == requestID else { return }
                let decision: MoriOfflineDecision
                if let preparedDecision { decision = preparedDecision }
                else {
                    do {
                        decision = try await MoriOfflineCoach.shared.decision(
                            question: latest.content, context: offlineContext, preferredLanguage: preferredLanguage,
                            previousLocalReply: previousLocalReply)
                    } catch is CancellationError { throw CancellationError() }
                    catch {
                        decision = MoriOfflineDecision(text: l10n.moriLocalReplyUnavailable, canAnswerLocally: false)
                    }
                }
                guard !Task.isCancelled, activeChatRequestID == requestID,
                      moriConversation.last?.id == latest.id, moriConversation.last?.localOnly == true else { return }
                let route: MoriAutomaticRoutingPolicy.Route = endpoint == resolvedMoriAIEndpoint
                    ? MoriAutomaticRoutingPolicy.route(canAnswerLocally: decision.canAnswerLocally,
                        localOnly: moriOfflineMode, configuredEndpoint: endpoint,
                        consentedEndpoint: moriAIConsentedEndpoint, automaticConsentEndpoint: moriAutomaticConsentEndpoint)
                    : .local
                let response: String
                switch route {
                case .local:
                    response = decision.text
                case .requestConsent(let recipient):
                    // No active model or network while waiting for the
                    // actual user's first necessary privacy authorization.
                    if autoConsentDeclinedThisSession { response = decision.text }
                    else {
                        pendingMoriAutoConsent = PendingMoriAutoConsent(messageID: latest.id, endpoint: recipient, decision: decision)
                        activeChatRequestID = nil
                        activeChatTask = nil
                        moriChatPhase = .idle
                        showMoriAutoConsent = true
                        return
                    }
                case .online(let recipient):
                    guard recipient == endpoint, onlineMoriRequestPermitted(for: recipient) else {
                        response = decision.text
                        break
                    }
                    let online = MoriChatMessage(role: "user", content: latest.content,
                        recipientEndpoint: recipient, id: latest.id)
                    moriConversation[moriConversation.count - 1] = online
                    guard persistMoriHistory() else {
                        moriConversation[moriConversation.count - 1] = latest
                        moriChatError = l10n.moriHistorySaveFailed
                        moriChatPhase = .failed
                        activeChatRequestID = nil
                        activeChatTask = nil
                        return
                    }
                    isLocal = false
                    activeChatRecipient = recipient
                    guard !Task.isCancelled, activeChatRequestID == requestID,
                          activeChatRecipient == endpoint && onlineMoriRequestPermitted(for: endpoint) else {
                        invalidateActiveOnlineMoriRequest(); return
                    }
                    response = try await MoriAIService.reply(endpoint: recipient, messages: moriConversation)
                }
                guard !Task.isCancelled, activeChatRequestID == requestID else { return }
                guard isLocal || (activeChatRecipient == endpoint && onlineMoriRequestPermitted(for: endpoint)) else {
                    invalidateActiveOnlineMoriRequest(); return
                }
                moriConversation.append(MoriChatMessage(role: "assistant", content: response,
                    localOnly: isLocal, recipientEndpoint: isLocal ? nil : endpoint))
                _ = persistMoriHistory()
                moriChatPhase = .responding
                try? await Task.sleep(nanoseconds: 420_000_000)
                guard activeChatRequestID == requestID else { return }
                moriChatPhase = .idle
                activeChatRequestID = nil
                activeChatTask = nil
                activeChatRecipient = nil
            } catch is CancellationError {
                guard activeChatRequestID == requestID else { return }
                moriChatPhase = .cancelled
                activeChatRequestID = nil
                activeChatTask = nil
                activeChatRecipient = nil
            } catch {
                guard activeChatRequestID == requestID else { return }
                if isLocal {
                    moriChatError = l10n.moriLocalReplyUnavailable
                } else {
                    moriChatError = l10n.moriOnlineError((error as? MoriAIServiceError) ?? .invalidResponse)
                }
                moriChatPhase = .failed
                activeChatRequestID = nil
                activeChatTask = nil
                activeChatRecipient = nil
            }
        }
        return true
    }

    private func cancelMoriConversation() {
        guard moriChatPhase == .thinking else { return }
        let task = activeChatTask
        activeChatRequestID = nil
        activeChatTask = nil
        activeChatRecipient = nil
        moriChatPhase = .cancelled
        task?.cancel()
    }

    private func moriDetailSpaceView(viewport: CGRect, physicalSafeArea: EdgeInsets) -> some View {
        let now = Date()
        return MoriDetailSpaceView(
            action: moriBehaviorFrame.action,
            accentColor: accentColor,
            appearance: moriAppearance,
            l10n: l10n,
            recentFocusMinutes: moriUserSignals.recentFocusMinutes ?? 0,
            motionIntensity: moriBehaviorFrame.motionIntensity,
            // Warm the measured destination before relinquishing the overlay.
            // Frame readiness and visibility are separate: no duplicate orb.
            isActive: scenePhase == .active && (moriSpaceContentVisible || moriTargetPreparing),
            isFocusActive: isRunning && !isBreakMode,
            isPresented: moriSpaceContentVisible,
            isClosing: moriTransitionDirection == .closing,
            revealProgress: moriRevealProgress,
            portalSource: moriSourceFrame,
            portalViewport: viewport,
            physicalSafeArea: physicalSafeArea,
            heroVisible: moriSpaceContentVisible,
            onHeroFrameReady: {
                if moriTargetPreparing { moriTargetFrameReady = true }
            },
            sessionCount: records.filter {
                MoriOfflineContext.isRecentSession(completedAt: $0.completedAt, durationSeconds: $0.durationSeconds, now: now)
            }.count,
            healthSignals: healthKitEnabled ? healthKit.latestSignals : nil,
            healthAccessRequested: healthKitEnabled && healthKit.hasRequestedAuthorization,
            healthNeedsCurrentReading: healthKitEnabled && healthKit.needsCurrentReading,
            healthAccessAvailable: healthKit.isAvailable,
            healthAccessIssue: healthAccessIssue,
            healthRequesting: healthKit.isRequestingAuthorization || healthPermissionRequestID != nil,
            onRequestHealthAccess: {
                guard healthKit.isAvailable, healthPermissionRequestID == nil, !healthKit.isRequestingAuthorization else { return }
                healthAccessIssue = false
                if healthKitEnabled && healthKit.hasRequestedAuthorization {
                    // A second tap refreshes samples; iOS will not necessarily show
                    // the authorization sheet again after the first request.
                    Task {
                        guard healthKitEnabled else { return }
                        await healthKit.refresh()
                    }
                } else {
                    // Permission disclosure is user-initiated from the visible card,
                    // never presented automatically on app launch.
                    showHealthPermissionIntro = true
                }
            },
            onDisableHealthAccess: {
                healthPermissionRequestID = nil
                healthAccessIssue = false
                healthKitEnabled = false
                healthKit.clear()
                moriHealthActionHistory = nil

                readinessSnapshotJSON = ""
            },
            healthDisclosureVisible: showHealthPermissionIntro,
            authorizationPending: showMoriAutoConsent,
            useLiquidGlass: useLiquidGlass,
            colorScheme: effectiveColorScheme,
            conversation: $moriConversation,
            chatPhase: moriChatPhase,
            energyBand: MoriBehaviorEngine.energyBand(for: moriPresentationState),
            chatError: moriChatError,
            onInteract: { _ in interactWithMori() },
            onSendMessage: { _ in interactWithMori() },
            onSubmitConversation: { submitMoriConversation() },
            onCancelConversation: { cancelMoriConversation() },
            historyReady: moriHistoryReady,
            historyIssue: moriHistoryIssue,
            onRetryHistory: { loadMoriHistoryIfNeeded() },
            onCreateTask: {
                taskEditorRequestedFromMori = true
                closeMoriSpace()
            },
            onClose: { closeMoriSpace() },
            draftMessage: $moriDraftMessage
        )

    }

    /// Bounded first-frame wait. A paused/suspended drawable must never trap
    /// navigation; normal rendering hands off only after a completed frame.
    @MainActor
    private func waitForMoriFrame(_ ready: () -> Bool) async {
        for _ in 0..<15 {
            if ready() || Task.isCancelled { return }
            try? await Task.sleep(for: .milliseconds(16))
        }
    }

    /// Back-pressure on slow GPUs: keep the travelling renderer until the
    /// actual last frame, not merely the nominal wall-clock animation end.
    @MainActor
    private func waitForMoriEndpoint() async {
        for _ in 0..<75 {
            if moriOverlayEndpointReady || Task.isCancelled { return }
            try? await Task.sleep(for: .milliseconds(16))
        }
    }

    /// Keep the current orb visible until the travelling renderer has a frame.
    /// Warm the destination again before that renderer relinquishes visibility.
    private func openMoriSpace() {
        guard !showMoriSpace, !moriWaveIsActive else { return }
        loadMoriHistoryIfNeeded()
        moriTransitionTask?.cancel()
        moriCloseWatchdog?.cancel()
        moriCloseWatchdog = nil
        moriTransitionDirection = .opening
        moriSpaceContentVisible = false
        moriParticleExpansion = 0
        moriRevealProgress = 0
        moriTargetFrame = .zero
        moriOverlayVisible = false
        moriOverlayFrameReady = false
        moriTargetFrameReady = false
        showMoriSpace = true
        if accessibilityReduceMotion {
            moriRevealProgress = 1
            moriSourceHidden = true
            moriSpaceContentVisible = true
            moriTransitionDirection = nil
            return
        }
        moriWaveIsActive = true
        moriTransitionTask = Task { @MainActor in
            await waitForMoriFrame { moriOverlayFrameReady && moriTargetFrame != .zero }
            guard !Task.isCancelled, showMoriSpace else { return }
            // A genuinely unavailable drawable must not make the source
            // disappear into a blank transition. Commit the real detail.
            guard moriOverlayFrameReady, moriTargetFrame != .zero else {
                settleInterruptedMoriTransition()
                return
            }
            moriSourceHidden = true
            moriOverlayVisible = true
            moriOverlayEndpointReady = false
            moriParticleExpansion = 1
            withAnimation(.linear(duration: MoriWaveDesign.duration)) { moriRevealProgress = 1 }
            try? await Task.sleep(for: .seconds(max(0, MoriWaveDesign.duration - 0.18)))
            guard !Task.isCancelled, showMoriSpace else { return }
            moriTargetPreparing = true
            try? await Task.sleep(for: .seconds(0.24))
            await waitForMoriFrame { moriTargetFrameReady }
            await waitForMoriEndpoint()
            guard !Task.isCancelled, showMoriSpace else { return }
            moriSpaceContentVisible = true
            moriOverlayVisible = false
            moriWaveIsActive = false
            moriTargetPreparing = false
            moriTransitionDirection = nil
            moriTransitionTask = nil
        }
    }

    // Closing is always available. While opening, reverse the same travelling
    // renderer in place: never reset it to the destination and flash a second orb.
    private func closeMoriSpace() {
        let action = MoriSpaceCloseAction.resolve(
            presented: showMoriSpace, direction: moriTransitionDirection,
            travellingVisible: moriOverlayVisible, reduceMotion: accessibilityReduceMotion
        )
        guard action != .ignore else { return }
        moriTransitionTask?.cancel()
        cancelMoriConversation()
        if action == .dismissUnrevealed {
            finishMoriClose()
            return
        }
        let reversing = action == .reverseVisible
        moriTransitionDirection = .closing
        moriTargetPreparing = false
        moriSourceFrameReady = false
        if !reversing {
            moriParticleExpansion = 1
            moriOverlayVisible = false
            moriOverlayFrameReady = false
        }
        moriWaveIsActive = true
        // GPU and keyboard layout callbacks must never leave the user's
        // navigation trapped. Normal close still hands off the rendered
        // endpoint; this independent deadline is only a recovery path.
        moriCloseWatchdog?.cancel()
        moriCloseWatchdog = Task { @MainActor in
            try? await Task.sleep(for: .seconds(MoriWaveDesign.closeWatchdogDuration))
            guard !Task.isCancelled, showMoriSpace, moriTransitionDirection == .closing else { return }
            moriTransitionTask?.cancel()
            finishMoriClose()
        }
        moriTransitionTask = Task { @MainActor in
            if !reversing { await waitForMoriFrame { moriOverlayFrameReady } }
            guard !Task.isCancelled, moriTransitionDirection == .closing else { return }
            guard reversing || moriOverlayFrameReady else {
                finishMoriClose()
                return
            }
            moriSpaceContentVisible = false
            moriOverlayVisible = true
            moriOverlayEndpointReady = false
            moriParticleExpansion = 0
            let duration = MoriWaveDesign.duration / MoriWaveDesign.style.returnSpeed
            // SwiftUI retargets the current presentation value; Metal's
            // MoriExpansionMotion also retargets without resetting position.
            withAnimation(.linear(duration: duration)) { moriRevealProgress = 0 }
            try? await Task.sleep(for: .seconds(max(0, duration - 0.18)))
            guard !Task.isCancelled else { return }
            moriSourcePreparing = true
            try? await Task.sleep(for: .seconds(0.24))
            await waitForMoriFrame { moriSourceFrameReady }
            await waitForMoriEndpoint()
            guard !Task.isCancelled, moriTransitionDirection == .closing else { return }
            finishMoriClose()
        }
    }

    // A backgrounded renderer has no drawable. Commit the intended stable
    // state while offscreen rather than leaving a hidden orb or disabled UI.
    private func settleInterruptedMoriTransition() {
        guard let direction = moriTransitionDirection else { return }
        moriTransitionTask?.cancel()
        moriTransitionTask = nil
        if direction == .closing {
            finishMoriClose()
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                moriParticleExpansion = 1
                moriRevealProgress = 1
                moriSourceHidden = true
                moriSpaceContentVisible = true
                moriOverlayVisible = false
                moriWaveIsActive = false
                moriTargetPreparing = false
                moriSourcePreparing = false
                moriTransitionDirection = nil
            }
        }
    }

    private func finishMoriClose() {
        if pendingMoriAutoConsent?.messageID != nil { finishPendingMoriAutoConsent(decline: false) }
        moriCloseWatchdog?.cancel()
        moriCloseWatchdog = nil
        moriTransitionDirection = nil
        moriTransitionTask = nil
        moriWaveIsActive = false
        moriOverlayVisible = false
        moriTargetPreparing = false
        moriSourcePreparing = false
        moriParticleExpansion = 0
        moriRevealProgress = 0
        moriSourceHidden = false
        moriSpaceContentVisible = false
        showMoriSpace = false
        if taskEditorRequestedFromMori { selectTab(.tasks, animated: false) }
    }

    // Keep the exact same modifier order and view identity while giving
    // the Swift compiler small opaque view expressions. No new containers,
    // type erasure, masks, or transitions are introduced.
    private var rootMainSurface: some View {
        mainContent
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .opacity(showMoriSpace && !moriWaveIsActive && moriSpaceContentVisible ? 0 : 1)
        .allowsHitTesting(!showMoriSpace && !moriWaveIsActive)
        .accessibilityHidden(showMoriSpace || moriWaveIsActive)
        .preferredColorScheme(effectivePreferredColorScheme)
        .tint(accentColor)
        .environment(\.locale, currentLocale)
        .compatHapticSelection(selectedTab)
        .compatHapticSelection(mode)
        .compatHapticSelection(languageRaw)
        .compatHapticSelection(glassAppearanceRaw)
        .modifier(ActionHapticsModifier(mediumTrigger: hapticMediumTrigger, successTrigger: hapticSuccessTrigger, warningTrigger: hapticWarningTrigger))
    }

    private var rootMainStateObservers: some View {
        rootMainSurface
        .onChange(of: tasks) { previous, _ in
            syncSelectedTaskAfterTaskMutation(previous: previous)
            if scenePhase == .active { syncHomeWidget() }
        }
        .onChange(of: isDraggingWheel) { _, active in
            if active {
                ordinaryWheelPublicationWork?.cancel()
                ordinaryWheelPublicationWork = nil
            } else {
                scheduleTimerTaskDurationCommit()
                scheduleOrdinaryWheelPublication()
            }
        }
        .onChange(of: moriConversation) { _, _ in
            if moriHistoryReady { _ = persistMoriHistory() }
        }
        .onChange(of: selectedTab) { _, _ in
        showMoriHistoryClearConfirmation = false
        pendingEndSessionID = nil
        confirmDeleteBgID = nil; confirmDeleteBgTask?.cancel()
        _ = commitPendingTimerTaskDuration()
        _ = flushOrdinaryWheelPublication(explicitBoundary: true)
        showDurationWheel = false; isDraggingWheel = false
        timelinePath.removeAll()
        resetStatsDayPresentation()
        }
        .onChange(of: statsRange) { _, _ in
        selectedStatsDetailDate = nil
        timelinePath.removeAll()
        resetStatsDayPresentation()
        }
        .onChange(of: scenePhase) { _, newPhase in
        if newPhase != .active { pendingEndSessionID = nil; showMoriHistoryClearConfirmation = false }
        if newPhase == .background {
            completionNotificationManager.noteBackground()
            _ = commitPendingTimerTaskDuration()
            _ = flushOrdinaryWheelPublication(explicitBoundary: true)
            settleInterruptedMoriTransition()
            FocusCompletionNotificationCoordinator.reconcile()
        }
        if newPhase == .active {
        completionNotificationManager.noteForeground()
        loadDataIfNeeded()
        loadTaskBoardIfNeeded()
        loadBackgroundGalleryIfNeeded()
        loadMoriHistoryIfNeeded()
        handleWidgetCommand()
        syncTimerWithClock()
        syncHomeWidget()
        reconcileLiveActivityAfterRestore()
        if completionReminderEnabled || selectedTab == .settings {
            Task { await completionNotificationManager.refreshAuthorization() }
        }
        if healthKitEnabled && healthKit.hasRequestedAuthorization {
            Task { await healthKit.refresh() }
        }
        }
        }
    }

    private var rootMoriStateObservers: some View {
        rootMainStateObservers
        .onChange(of: moriOfflineMode) { _, _ in
            cancelIncompatibleOnlineMoriRequest()
        }
        .onChange(of: resolvedMoriAIEndpoint) { _, endpoint in
            // A changed recipient requires new explicit permission
            // before a new send. Editing an invalid URL never sends.
            if let pending = pendingMoriAutoConsent, pending.endpoint != endpoint {
                finishPendingMoriAutoConsent(decline: false)
            }
            if (!moriAIConsentedEndpoint.isEmpty && moriAIConsentedEndpoint != endpoint) ||
                (!moriAutomaticConsentEndpoint.isEmpty && moriAutomaticConsentEndpoint != endpoint) {
                revokeMoriAIConsent()
            }
            cancelIncompatibleOnlineMoriRequest()
        }
        .onChange(of: moriAIConsentedEndpoint) { _, _ in
            cancelIncompatibleOnlineMoriRequest()
        }
        .onChange(of: moriAutomaticConsentEndpoint) { _, _ in
            cancelIncompatibleOnlineMoriRequest()
        }
        .onChange(of: accessibilityReduceMotion) { _, reduced in
            if reduced {
                settleInterruptedMoriTransition()
            }
        }
        .onDisappear {
            pendingEndSessionID = nil
            confirmDeleteBgTask?.cancel(); mottoResetTask?.cancel(); photoLoadTask?.cancel()
            cancelBackgroundGalleryWork(); timerTaskDurationWork?.cancel()
            _ = flushOrdinaryWheelPublication(explicitBoundary: true)
            ordinaryWheelPublicationWork?.cancel()
            ordinaryWheelPublicationWork = nil
            settleInterruptedMoriTransition(); resetStatsDayPresentation()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in handlePhotoSelection(newItem) }
        .onChange(of: healthKit.snapshot) { _, current in
            // The current reading affects the live presentation only.
            // Do not apply a health event to the persisted Mori identity.
            readinessSnapshotJSON = ""
            if current == nil { moriHealthActionHistory = nil }
        }
        .onChange(of: healthKit.latestSignals) { _, _ in
            if liveHealthReadiness == nil {

                readinessSnapshotJSON = ""
            }
        }
        .onChange(of: moriActionObservation) { _, observation in recordMoriAction(observation) }
    }

    private var rootMainLifecycle: some View {
        rootMoriStateObservers
        .onAppear { handleRootAppearance() }
        .onReceive(ticker) { _ in handleRootTick() }
        .task {
        if healthKitEnabled && healthKit.isAvailable && healthKit.hasRequestedAuthorization {
            await healthKit.refresh()
        }
        }
    }

    private func handleRootAppearance() {
        if moriAIEndpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            moriAIEndpoint = "https://zhixu-mori-ai.zhixu-mori.workers.dev"
        }
        if scenePhase == .active { completionNotificationManager.noteForeground() }
        loadDataIfNeeded()
        // A LiveActivityIntent may launch the process in the background
        // specifically to write the timer. The initial inactive UI must
        // not replace that snapshot with a stale idle state.
        if scenePhase == .active {
            loadMoriHistoryIfNeeded()
            loadBackgroundGalleryIfNeeded()
            handleWidgetCommand()
            syncHomeWidget()
            reconcileLiveActivityAfterRestore()
        }
    }

    private func handleRootTick() {
        // Existing foreground clock releases old readings only, never
        // schedules or performs an additional HealthKit query.
        if scenePhase == .active { healthKit.discardExpiredReading() }
        handleWidgetCommand()
        if scenePhase == .active && (selectedTab == .timer || selectedTab == .readiness || selectedTab == .timeline) {
        moriClockTick = (moriClockTick + 1) % 10_000
        }
        handleTick()
    }

    @State private var wallpaperViewport: CGRect = .zero

    var body: some View {
        Group {
            if #available(iOS 27.1, *) {
                reservedViewportRoot
            } else {
                presentedRoot
            }
        }
        .background {
            // Measure the actual full window independently of the keyboard,
            // navigation host, modal sheet and any Duo reserved pane.
            GeometryReader { geometry in
                Color.clear
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                        if frame.width > 0 && frame.height > 0 { wallpaperViewport = frame }
                    }
            }
            .ignoresSafeArea(.all)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .background { pageBackdrop }
        .environment(\.focusEdgeCanvas, themeCanvas)
        .environment(\.focusWallpaperSample, currentWallpaperSample)
    }

    private var currentWallpaperSample: FocusWallpaperSample? {
#if canImport(UIKit)
        guard let photo = activeBackgroundPhoto, photo.id == activeBgImageID,
              !activeBgImageID.isEmpty, !wallpaperViewport.isEmpty else { return nil }
        return FocusWallpaperSample(image: Image(uiImage: photo.image), window: wallpaperViewport,
                                    userBlur: CGFloat(bgImageBlur))
#else
        return nil
#endif
    }

    private var detailWallpaperSample: FocusWallpaperSample? {
        guard var sample = currentWallpaperSample else { return nil }
        sample.veil = effectiveColorScheme == .dark ? Color(white: 0.23).opacity(0.62) : Color.white.opacity(0.56)
        return sample
    }

    /// Use the current system's local active regions, not a phone model or
    /// cached screen. This wrapper does not rebuild the interactive tree on
    /// fold/unfold; only its padding changes. The same backdrop spans the
    /// unused part of a divided display without duplicating any live controls.
    @available(iOS 27.1, *)
    private var reservedViewportRoot: some View {
        GeometryReader { geometry in
            let layout = FocusReservedViewport.resolve(size: geometry.size,
                divisions: geometry.reservedRegions(kind: .division).filter(\.isActive).map(\.frame),
                occlusions: geometry.reservedRegions(kind: .occlusion).filter(\.isActive).map(\.frame),
                dockEdge: focusVerticalDockEdge)
            ZStack {
                // The shared window backdrop already spans the unused pane.
                presentedRoot
                    .padding(.top, layout.top)
                    .padding(.bottom, layout.bottom)
                    .padding(.leading, layout.leading)
                    .padding(.trailing, layout.trailing)
                    .allowsHitTesting(layout.pane.width > 0 && layout.pane.height > 0)
                    .accessibilityHidden(layout.pane.width == 0 || layout.pane.height == 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var presentedRoot: some View {
        GeometryReader { transitionGeometry in
            ZStack {
            rootMainLifecycle
            .simultaneousGesture(
                DragGesture(minimumDistance: 26, coordinateSpace: .local)
                    .onEnded { value in
                        guard !showMoriSpace, !moriWaveIsActive, !isDraggingWheel,
                              selectedTab != .readiness,
                              selectedTab != .tasks, selectedTab != .timeline,
                              !timelineDetailActive else { return }
                        let dx = value.translation.width
                        let dy = value.translation.height
                        // Page navigation is restricted to the outermost edge,
                        // outside the task and record row hit regions.
                        let edgeSwipeInset: CGFloat = 16
                        let beganAtEdge = value.startLocation.x < edgeSwipeInset ||
                            value.startLocation.x > transitionGeometry.size.width - edgeSwipeInset
                        guard beganAtEdge, abs(dx) > 72, abs(dx) > abs(dy) * 1.35 else { return }
                        let tabs = DockTab.primaryTabs
                        guard let index = tabs.firstIndex(of: selectedTab) else { return }
                        let nextIndex = dx < 0 ? index + 1 : index - 1
                        guard tabs.indices.contains(nextIndex) else { return }
                        selectTab(tabs[nextIndex])
                    },
                including: (timelineDetailActive || selectedTab == .tasks || selectedTab == .timeline) ? .subviews : .all
            )
                if showMoriSpace {
                    // The wave reveals only the live background material.
                    // Complete foreground controls and text move independently
                    // with the same progress; never slice them with a radial mask.
                    // The full-screen optical sweep and intact travelling orb remain above both.
                    moriThemeBackdrop
                        .modifier(MoriPortalOptics(progress: moriRevealProgress, source: moriSourceFrame,
                                                    viewport: transitionGeometry.frame(in: .global)))
                        .mask(MoriWaveMask(progress: moriRevealProgress, source: moriSourceFrame))
                        .ignoresSafeArea(.container)
                        .allowsHitTesting(false)
                        .zIndex(1)
                    moriDetailSpaceView(viewport: transitionGeometry.frame(in: .global),
                                        physicalSafeArea: transitionGeometry.safeAreaInsets)
                        .environment(\.focusWallpaperSample, detailWallpaperSample)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .allowsHitTesting(moriSpaceContentVisible && !moriWaveIsActive)
                        .accessibilityHidden(!moriSpaceContentVisible || moriWaveIsActive)
                        .zIndex(2)
                }
                if selectedTab == .timeline && !timelineDetailActive {
                    GeometryReader { full in
                        let bounds = full.frame(in: .global)
                        let sourceFrame = moriSourceFrame == .zero
                            ? CGRect(x: full.size.width * 0.5 - 56, y: full.size.height * 0.30 - 56, width: 112, height: 112)
                            : MoriWaveGeometry.localFrame(moriSourceFrame, in: bounds)
                        let destinationFrame = moriTargetFrame == .zero
                            ? CGRect(x: full.size.width * 0.5 - 56, y: 64, width: 112, height: 112)
                            : MoriWaveGeometry.localFrame(moriTargetFrame, in: bounds)
                        let h = max(1, full.size.height)
                        let w = max(1, full.size.width)
                        let sourceAnchor = CGPoint(x: sourceFrame.midX / w, y: sourceFrame.midY / h)
                        let targetAnchor = CGPoint(x: destinationFrame.midX / w, y: destinationFrame.midY / h)
                        ZStack {
                            MoriWaveOverlay(progress: moriRevealProgress, source: sourceFrame)
                                .opacity(moriOverlayVisible ? 1 : 0)
                            MoriParticleView(
                                action: moriBehaviorFrame.action,
                                chatPhase: moriChatPhase,
                                energyBand: MoriBehaviorEngine.energyBand(for: moriPresentationState),
                                motionIntensity: moriBehaviorFrame.motionIntensity,
                                isActive: scenePhase == .active && moriWaveIsActive,
                                isFocusActive: isRunning && !isBreakMode,
                                prefersReducedCadence: false,
                                appearance: moriAppearance,
                                expansion: Double(moriParticleExpansion),
                                expansionAnchor: sourceAnchor,
                                expansionTarget: targetAnchor,
                                expansionBaseScale: Double(sourceFrame.height / h),
                                expansionTargetScale: Double(destinationFrame.height / h),
                                expansionTransitionDuration: moriParticleExpansion > 0
                                    ? MoriWaveDesign.duration
                                    : MoriWaveDesign.duration / MoriWaveDesign.style.returnSpeed,
                                onFirstFrameReady: {
                                    if moriWaveIsActive { moriOverlayFrameReady = true }
                                },
                                onTransitionEndpointReady: { endpoint in
                                    if moriWaveIsActive && abs(endpoint - Float(moriParticleExpansion)) <= 0.001 {
                                        moriOverlayEndpointReady = true
                                    }
                                }
                            )
                            .opacity(moriOverlayVisible ? 1 : 0)
                        }
                    }
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .zIndex(3)
                }

            }
        }
        .overlay(alignment: .topTrailing) {
            // The close control stays available outside the transitioning
            // foreground even if the renderer is still warming up.
            if showMoriSpace && (!moriSpaceContentVisible || moriWaveIsActive) {
                // During travel the detail layer is intentionally noninteractive.
                // The very same 44pt native control remains above it.
                GeometryReader { proxy in
                    let grid = FocusVisualGrid.resolve(width: proxy.size.width, regular: horizontalSizeClass == .regular)
                    MoriCloseControl(l10n: l10n, useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme) {
                        if moriTransitionDirection == .closing {
                            moriTransitionTask?.cancel()
                            finishMoriClose()
                        } else {
                            closeMoriSpace()
                        }
                    }
                    .equalChromeInsets(grid.horizontalMargin, column: grid.contentMaxWidth, alignment: .trailing)
                }
            }
        }
        .onPreferenceChange(MoriSourceFramePreferenceKey.self) { frame in
            if frame != .zero { moriSourceFrame = frame }
        }
        .onPreferenceChange(MoriHeroFramePreferenceKey.self) { frame in
            if frame != .zero { moriTargetFrame = frame }
        }
        // Present permission disclosure above the full-screen Mori layer as well
        // as the main tab content; attaching it to the hidden main view caused
        // the dialog to be obscured when the user tapped a Mori health card.
        .confirmationDialog(l10n.moriAIConsentDialogTitle, isPresented: $showMoriAutoConsent, titleVisibility: .visible) {
            Button(pendingMoriAutoConsent?.messageID == nil ? l10n.moriAutoPermissionAllow : l10n.moriAIConsentAgree,
                   action: grantMoriAutomaticConsent)
            Button(l10n.moriAIConsentCancel, role: .cancel) { finishPendingMoriAutoConsent(decline: true) }
        } message: {
            Text(l10n.moriAIConsentDialogMessage(endpoint: pendingMoriAutoConsent?.endpoint ?? resolvedMoriAIEndpoint))
        }
        .onChange(of: showMoriAutoConsent) { _, shown in
            if !shown {
                Task { @MainActor in
                    await Task.yield()
                    if !showMoriAutoConsent && pendingMoriAutoConsent != nil {
                        finishPendingMoriAutoConsent(decline: false)
                    }
                }
            }
        }
        .confirmationDialog(l10n.moriHistoryClearTitle, isPresented: $showMoriHistoryClearConfirmation, titleVisibility: .visible) {
            Button(l10n.moriHistoryClear, role: .destructive) { clearConfirmedMoriHistory() }
            Button(l10n.cancel, role: .cancel) {}
        } message: {
            Text(l10n.moriHistoryClearMessage)
        }
        .alert(l10n.bgPhotoIssueTitle, isPresented: $showBgPhotoIssue) {
            Button(l10n.cancel, role: .cancel) {}
        } message: {
            Text(bgPhotoIssueMessage)
        }
        .alert(recordRemovalAwaitingSync ? l10n.recordRemovalBlockedTitle : l10n.recordStorageWarning,
               isPresented: $showRecordStorageWarning) {
            Button(l10n.recordStorageRetry) { retryRecordPersistence() }
            Button(l10n.cancel, role: .cancel) {}
        } message: {
            Text(recordRemovalAwaitingSync ? l10n.recordRemovalBlockedMessage : l10n.recordStorageMessage)
        }
        .alert(
            Text(l10n.healthPermissionIntroTitle),
            isPresented: $showHealthPermissionIntro
        ) {
            Button(l10n.healthPermissionIntroContinue) {
                healthPermissionIntroSeen = true
                guard healthKit.isAvailable, healthPermissionRequestID == nil else { return }
                let requestID = UUID()
                healthPermissionRequestID = requestID
                healthAccessIssue = false
                Task { @MainActor in
                    let requested = await healthKit.requestAuthorization()
                    guard healthPermissionRequestID == requestID else { return }
                    healthPermissionRequestID = nil
                    if requested {
                        healthKitEnabled = true
                        await healthKit.refresh()
                    } else {
                        healthKitEnabled = false
                        healthKit.clear()
                        moriHealthActionHistory = nil

                        readinessSnapshotJSON = ""
                        healthAccessIssue = true
                    }
                }
            }
            Button(l10n.healthPermissionIntroLater, role: .cancel) {
                healthPermissionIntroSeen = true
            }
        } message: {
            Text(l10n.healthPermissionIntroMessage)
        }
    }

    /// Owner's current direction: a main Dock tab switches immediately,
    /// with no page wave, optical sweep, mask, fade or induced blank frame.
    /// The native tab bar still provides its own local touch feedback.
    private func selectTab(_ tab: DockTab, animated _: Bool = true) {
        guard tab != selectedTab else { return }
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { _ = dockSelection.select(tab) }
    }

    private func dockPages(profile: DeviceLayoutProfile) -> some View {
        // Mount pages on first use, then keep their real identities and scroll
        // positions across selections. Only the active page owns interaction,
        // live renderers, anchors and requested commands. The shared backdrop
        // below this ZStack never changes or cross-fades when selecting a tab.
        ZStack {
            ForEach(DockTab.allCases.filter { dockSelection.hasMounted($0) }) { tab in
                let ownsPage = dockSelection.owns(tab)
                activeTabContent(tab: tab, profile: profile, ownsPage: ownsPage)
                    .environment(\.focusDockLayerOwner, ownsPage)
                    .environment(\.focusScrollCoverageSink, { coverage in
                        guard ownsPage else { return }
                        if dockScrollCoverage[tab] != coverage {
                            dockScrollCoverage[tab] = coverage
                        }
                    })
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .opacity(ownsPage ? 1 : 0)
                    .zIndex(ownsPage ? 1 : 0)
                    .allowsHitTesting(ownsPage)
                    .accessibilityHidden(!ownsPage)
            }
        }
    }

    private var mainContent: some View {
        GeometryReader { outerGeo in
            let sideWidth = FocusDockPlacementPolicy.sideWidth(available: outerGeo.size.width, edge: focusVerticalDockEdge)
            let sideEdge = sideWidth > 0 ? focusVerticalDockEdge : nil
            let leadingDock = sideEdge == .leading ? sideWidth : 0
            let trailingDock = sideEdge == .trailing ? sideWidth : 0
            let sideAlignment: Alignment = sideEdge == .leading ? .leading : .trailing
            let profile = DeviceLayoutProfile.resolve(width: max(0, outerGeo.size.width - sideWidth),
                                                       height: outerGeo.size.height, hSize: horizontalSizeClass)
            let coverage = dockScrollCoverage[selectedTab] ?? FocusScrollEdgeCoverage()
            let dockHeight: CGFloat = sideEdge == nil ? floatingDockHeight : 0
            let nativeFrost = focusUsesNativeScrollFrost(wallpaper: currentWallpaperSample)
            let frost = FocusPhysicalEdgeFrost.resolve(topSafe: outerGeo.safeAreaInsets.top,
                bottomSafe: outerGeo.safeAreaInsets.bottom, leadingSafe: outerGeo.safeAreaInsets.leading,
                trailingSafe: outerGeo.safeAreaInsets.trailing, verticalDock: sideEdge,
                keyboardFocused: mottoFocused || endpointFocused, bottomControl: sideEdge == nil)
            // The scroll observer feathers each real viewport inside the
            // reserved chrome. Exterior frost still owns the safe areas.
            NavigationStack(path: $timelinePath) {
                ZStack {
                    dockPages(profile: profile)
                        .environment(\.focusChromeMargins, FocusChromeMargins(
                            top: 8, bottom: 8,
                            horizontal: profile.horizontalMargin,
                            topClearance: 0, bottomClearance: 0,
                            nativeVerticalEdges: nativeFrost, hasBottomControl: sideEdge == nil))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .focusReservedVerticalChrome(top: floatingHeaderHeight, bottom: dockHeight, native: nativeFrost)
                    if !nativeFrost && (coverage.showsTopMaterial || currentWallpaperSample != nil) && frost.top > 0 {
                        FocusFloatingChromeFrost(top: true, coverage: coverage.top)
                            .frame(height: frost.top)
                            .frame(maxHeight: .infinity, alignment: .top)
                            .ignoresSafeArea(.container, edges: .top)
                            .allowsHitTesting(false)
                    }
                    if !nativeFrost && (coverage.showsBottomMaterial || currentWallpaperSample != nil) && frost.bottom > 0 {
                        FocusFloatingChromeFrost(top: false, coverage: coverage.bottom)
                            .frame(height: frost.bottom)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                            .ignoresSafeArea(.container, edges: .bottom)
                            .allowsHitTesting(false)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .top) {
                        headerBar
                            .padding(.horizontal, profile.horizontalMargin)
                            .padding(.vertical, selectedTab == .readiness ? profile.horizontalMargin : 12)
                            .frame(maxWidth: profile.contentMaxWidth)
                            .frame(maxWidth: .infinity)
                            .background {
                                GeometryReader { measure in
                                    Color.clear
                                        .onAppear { floatingHeaderHeight = measure.size.height }
                                        .onChange(of: measure.size.height) { _, h in floatingHeaderHeight = h }
                                }
                            }
                    }
                    .overlay(alignment: .bottom) {
                        if sideEdge == nil {
                            bottomDock(profile: profile, nativeFrost: nativeFrost).id(useLiquidGlass)
                                // Give the native tab bar the physical bottom safe-area space,
                                // rather than floating its entire host above the home indicator.
                                .padding(.bottom, useLiquidGlass && !FocusDockPlacementPolicy.usesCompactMenu(available: profile.viewportWidth) ? -outerGeo.safeAreaInsets.bottom : 0)
                                .background {
                                    GeometryReader { measure in
                                        Color.clear
                                            .onAppear { floatingDockHeight = measure.size.height }
                                            .onChange(of: measure.size.height) { _, h in floatingDockHeight = h }
                                    }
                                }
                        }
                    }
                    // The page tree is always mounted once. Only its available
                    // width and measured chrome margin change when the OS
                    // moves navigation to a side; no page transition is added.
                    .padding(.leading, leadingDock)
                    .padding(.trailing, trailingDock)
                    .overlay(alignment: sideAlignment) {
                        if let sideEdge, frost.side > 0 {
                            FocusFloatingChromeFrost(boundary: sideEdge == .leading ? .leading : .trailing)
                                .frame(width: frost.side)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: sideAlignment)
                                .ignoresSafeArea(.container, edges: sideEdge == .leading ? .leading : .trailing)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                    .overlay(alignment: sideAlignment) {
                        if sideEdge != nil {
                            FocusVerticalDock(selectedTab: Binding(get: { selectedTab.primaryDockTab }, set: { selectTab($0) }),
                                              accentColor: accentColor, colorScheme: effectiveColorScheme,
                                              useLiquidGlass: useLiquidGlass, l10n: l10n)
                                .frame(width: sideWidth)
                                .frame(maxHeight: .infinity, alignment: .center)
                        }
                    }
                .background { pageBackdrop }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: TimelineRoute.self) { route in
                    timelineDestination(route, profile: profile)
                }
            }
            // The single outer backdrop shares the exact image transform
            // with this navigation surface, even at the physical safe edges.
        }
        .sheet(item: $statsDetailRoute, onDismiss: completeStatsDayDismissal) { route in
            statsDayPresentation(date: route.date)
                .focusNavigationDestination(route.id, in: statsDetailNamespace, enabled: !accessibilityReduceMotion)
        }
    }

    // Each navigation surface owns its opaque base. Glass can sample the
    // wallpaper without exposing a second set of records during a push/pop.
    private var pageBackdrop: some View {
        ZStack {
            themeCanvas
            backgroundLayer
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func activeTabContent(tab: DockTab, profile: DeviceLayoutProfile, ownsPage: Bool) -> some View {
        let content: AnyView

        switch tab {
        case .timer:
            content = AnyView(timerTabView(profile: profile))
        case .tasks:
            content = AnyView(
                TaskBoardView(
                    tasks: tasks,
                    storageReady: taskBoardReady,
                    onRetryStorage: {
                        nextTaskRetryAt = .distantPast
                        loadTaskBoardIfNeeded()
                    },
                    onSaveTask: saveTaskFromEditor,
                    onSetCompleted: setTaskCompletion,
                    onDeleteTask: deleteTask,
                    l10n: l10n,
                    accentColor: accentColor,
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: effectiveColorScheme,
                    onSelect: { task in
                        handleWidgetCommand()
                        guard !isRunning && !isPaused, commitPendingTimerTaskDuration(),
                              let current = tasks.first(where: { $0.id == task.id && !$0.isCompleted }) else { return }
                        if selectedTask == nil { rememberOrdinaryFocusPlan() }
                        selectedTaskID = current.id
                        applyTaskPlan(current)
                        syncHomeWidget()
                        selectTab(.timer)
                    },
                    createRequested: $taskEditorRequestedFromMori,
                    ownsPage: ownsPage,
                    contentMaxWidth: profile.contentMaxWidth,
                    rowAvailableWidth: profile.visibleContentWidth
                )
            )
        case .readiness:
            content = AnyView(readinessTabView(profile: profile))
        case .timeline:
            content = AnyView(timelineOverviewView(profile: profile, ownsPage: ownsPage))
        case .settings:
            content = AnyView(settingsTabView(profile: profile, ownsPage: ownsPage))
        }

        return content
    }

    private func handlePhotoSelection(_ newItem: PhotosPickerItem?) {
        photoLoadTask?.cancel()
        photoLoadTask = nil
        bgImportToken = nil
        guard let newItem else { return }
#if canImport(UIKit)
        cancelBackgroundSelection()
        let generation = UUID()
        bgImportToken = generation
        photoLoadTask = Task {
            // Even selecting the same underlying asset twice gives distinct
            // operations. An old cancelled operation cannot clear a new one.
            defer {
                if bgImportToken == generation {
                    bgImportToken = nil
                    photoLoadTask = nil
                    if selectedPhotoItem == newItem { selectedPhotoItem = nil }
                }
            }
            let imported = try? await newItem.loadTransferable(type: FocusBackgroundPhotoImport.self)
            guard !Task.isCancelled, bgImportToken == generation, selectedPhotoItem == newItem else { return }
            guard let imported else { reportBgPhotoIssue(l10n.bgPhotoSaveFailed); return }
            defer { imported.removeTemporaryCopy() }
            // One serial non-main native pixel decode/encode. The imported
            // temporary-file owner stays alive until processing has finished.
            let prepared = await FocusBackgroundPhotoDecoder.shared.prepareImport(at: imported.url)
            guard !Task.isCancelled, bgImportToken == generation, selectedPhotoItem == newItem else { return }
            guard let prepared else { reportBgPhotoIssue(l10n.bgPhotoSaveFailed); return }
            // The real last choice and available capacity must still match
            // before writing any persistent derivative. No suspension between
            // that check, the protected JPEG save and the index transaction.
            guard bgGalleryReady, savedBgImages.count < maxSavedBgImages else { return }
            guard let saved = BackgroundGalleryStore.saveJPEG(prepared.jpegData) else {
                reportBgPhotoIssue(l10n.bgPhotoSaveFailed); return
            }
            let proposed = savedBgImages + [saved]
            guard commitBgGallery(proposed) else {
                // Only this new derivative may be cleaned up. An exceptional
                // failed cleanup leaves a retryable entry, not another full image.
                if !BackgroundGalleryStore.delete(saved.filename) {
                    savedBgImages.append(saved)
                    if let thumbnail = prepared.decoded.thumbnail { cacheBackgroundThumbnail(thumbnail, for: saved) }
                }
                reportBgPhotoIssue(l10n.bgPhotoSaveFailed)
                return
            }
            cancelBackgroundSelection()
            installActiveBackground(prepared.decoded, for: saved, animated: false)
            hapticSuccessTrigger += 1
        }
#endif
    }

    private func cancelBackgroundGalleryWork() {
#if canImport(UIKit)
        cancelBackgroundImport()
        cancelBackgroundSelection()
        bgThumbnailTask?.cancel()
        bgThumbnailTask = nil
        bgThumbnailToken = nil
#endif
    }

#if canImport(UIKit)
    private func cancelBackgroundSelection() {
        bgSelectionTask?.cancel()
        bgSelectionTask = nil
        bgPhotoLoadGate.cancelSelection()
    }

    private func cancelBackgroundImport() {
        photoLoadTask?.cancel()
        photoLoadTask = nil
        bgImportToken = nil
        selectedPhotoItem = nil
    }

    private func clearBackgroundSelectionForColor() {
        cancelBackgroundImport()
        cancelBackgroundSelection()
        activeBackgroundPhoto = nil
        activeBgImageID = ""
        bgImageBlur = 0
    }

    private func currentBackgroundFilename(id: String) -> String? {
        savedBgImages.first(where: { $0.id == id })?.filename
    }

    private func cacheBackgroundThumbnail(_ thumbnail: CGImage, for item: SavedBgImageItem) {
        guard bgPhotoLoadGate.canAcceptThumbnail(id: item.id, filename: item.filename,
                                                 currentFilename: currentBackgroundFilename(id: item.id)) else { return }
        // Preserve all legacy index entries, even if older builds exceeded
        // today's limit. Only their transient thumbnail cache has a budget.
        if bgThumbnailCache[item.id] == nil && bgThumbnailCache.count >= FocusBackgroundPhotoBudget.maximumThumbnailCount {
            let evict = savedBgImages.first(where: {
                $0.id != activeBgImageID && $0.id != item.id && bgThumbnailCache[$0.id] != nil
            })?.id ?? bgThumbnailCache.keys.first(where: { $0 != activeBgImageID && $0 != item.id })
            if let evict { bgThumbnailCache.removeValue(forKey: evict) }
        }
        guard bgThumbnailCache[item.id] != nil || bgThumbnailCache.count < FocusBackgroundPhotoBudget.maximumThumbnailCount else { return }
        bgThumbnailCache[item.id] = UIImage(cgImage: thumbnail)
    }

    private func installActiveBackground(_ decoded: FocusBackgroundDecodedPhoto, for item: SavedBgImageItem,
                                         animated: Bool) {
        if let thumbnail = decoded.thumbnail { cacheBackgroundThumbnail(thumbnail, for: item) }
        withAnimation(animated && !accessibilityReduceMotion ? .easeInOut(duration: 0.22) : nil) {
            activeBackgroundPhoto = ActiveBackgroundPhoto(id: item.id,
                image: UIImage(cgImage: decoded.active), isDark: decoded.isDark)
            activeBgImageID = item.id
        }
    }

    private func selectBackgroundPhoto(_ item: SavedBgImageItem, initiatedByUser: Bool = true) {
        if initiatedByUser {
            // The most recent deliberate selection wins over an unfinished
            // picker import or selection. Keep the old visible photo until
            // the new bounded image is actually ready.
            cancelBackgroundImport()
        }
        cancelBackgroundSelection()
        if activeBgImageID == item.id && activeBackgroundPhoto?.id == item.id { return }
        guard bgPhotoLoadGate.canAcceptThumbnail(id: item.id, filename: item.filename,
                                                 currentFilename: currentBackgroundFilename(id: item.id)),
              let url = BackgroundGalleryStore.fileURL(for: item.filename),
              let request = bgPhotoLoadGate.beginSelection(id: item.id, filename: item.filename) else {
            if initiatedByUser { reportBgPhotoIssue(l10n.bgPhotoReadFailed) }
            return
        }
        bgSelectionTask = Task {
            let decoded = await FocusBackgroundPhotoDecoder.shared.selectedPhoto(at: url)
            guard !Task.isCancelled, bgPhotoLoadGate.canAcceptSelection(request,
                currentFilename: currentBackgroundFilename(id: item.id)) else { return }
            bgSelectionTask = nil
            bgPhotoLoadGate.cancelSelection()
            guard let decoded else {
                if initiatedByUser { reportBgPhotoIssue(l10n.bgPhotoReadFailed) }
                return
            }
            installActiveBackground(decoded, for: item, animated: initiatedByUser)
        }
    }
#endif

    private func reportBgPhotoIssue(_ message: String) {
        bgPhotoIssueMessage = message
        showBgPhotoIssue = true
    }

    private var backgroundLayer: some View {
        ZStack {
#if canImport(UIKit)
            if let photo = activeBackgroundPhoto, photo.id == activeBgImageID, !activeBgImageID.isEmpty {
                GeometryReader { geo in
                    let local = geo.frame(in: .global)
                    let sample = FocusWallpaperGeometry.resolve(window: wallpaperViewport, local: local)
                    // Every real backdrop uses the same window-sized aspect
                    // fill, not a second safe-area-sized crop. The image is
                    // not stored or read a second time.
                    Image(uiImage: photo.image).resizable().scaledToFill()
                        .frame(width: sample.width, height: sample.height)
                        .blur(radius: bgImageBlur)
                        .scaleEffect(bgImageBlur > 0 ? 1.06 : 1.0)
                        .clipped()
                        .position(x: sample.midX, y: sample.midY)
                }
            } else { themeCanvas }
#else
            themeCanvas
#endif
        }.animation(.easeInOut(duration: 0.4), value: accentColor)
        .clipped()
    }

    private var moriThemeBackdrop: some View {
        ZStack {
            // Same opaque theme canvas as the source; only photos use a
            // restrained readable veil. Solid custom colors stay unchanged.
            themeCanvas
            backgroundLayer
            if hasActiveBgImage {
                Rectangle().fill(effectiveColorScheme == .dark ? Color(white: 0.23).opacity(0.62) : Color.white.opacity(0.56))
            }
        }
    }

    private var themeCanvas: Color {
        // Preserve an explicitly chosen background color. The default canvas
        // is quiet and neutral: accent color belongs to actions and data, and
        // a dark charcoal canvas lets the pure-black Mori silhouette exist.
        if let custom = Color(hex: bgHex), !bgHex.isEmpty { return custom }
        return effectiveColorScheme == .dark ? Color(white: 0.115) : Color(white: 0.985)
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            if selectedTab == .readiness {
                Button {
                    selectTab(.timeline)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 18, height: 18)
                    .contentShape(Circle())
                }
                .modifier(FocusNativeCircularButtonStyle(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme))
                .accessibilityLabel(l10n.secondaryBackLabel)
            }
            Text(selectedTab == .timer ? homeHeaderTitle : l10n.tabTitle(selectedTab))
                .privacySensitive(selectedTab == .timer && !customMotto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .font(.system(size: selectedTab == .timer && !customMotto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 22 : 26, weight: .bold, design: .rounded))
                .foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .contain)
    }

    private var modeSwitcherID: String {
        "modeLiquid-" + appLanguage.rawValue + "-" + (effectiveColorScheme == .dark ? "d" : "l")
    }

    @ViewBuilder
    private func modeSwitcher(profile: DeviceLayoutProfile) -> some View {
        let width = min(248, profile.visibleContentWidth)
        let compact = FocusCompactGeometry.compactControls(width: width,
            accessibilityText: timerTextSize.isAccessibilitySize, minimum: 220)
        Group {
            if compact {
                Picker(l10n.timerModeTitle, selection: Binding(get: { mode }, set: { switchMode(to: $0) })) {
                    ForEach(ClockMode.allCases) { item in Text(l10n.modeLabel(item)).tag(item) }
                }
                .pickerStyle(.menu)
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityIdentifier("timer.mode")
            } else if useLiquidGlass {
                Picker("", selection: Binding(get: { mode }, set: { newMode in switchMode(to: newMode) })) {
                    ForEach(ClockMode.allCases) { item in Text(l10n.modeLabel(item)).tag(item) }
                }.pickerStyle(.segmented).frame(width: width).id(modeSwitcherID)
                .accessibilityLabel(l10n.timerModeTitle)
            } else {
                HStack(spacing: 0) {
                    ForEach(ClockMode.allCases) { item in
                        let selected = mode == item
                        Button { switchMode(to: item) } label: {
                            Text(l10n.modeLabel(item)).font(.system(size: 13, weight: selected ? .semibold : .medium))
                                .foregroundStyle(selected ? Color.primary : Color.secondary)
                                .lineLimit(1).minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity)
                                .frame(height: 27)
                                .background {
                                    if selected {
                                        Capsule().fill(effectiveColorScheme == .dark ? Color.white.opacity(0.24) : Color.white)
                                            .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                                            .matchedGeometryEffect(id: "frostedModeThumb", in: modePillNamespace)
                                    }
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }.buttonStyle(SpringCapsuleStyle(pressedScale: 0.97))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 2.5).frame(width: width, height: 44)
                .background {
                    Capsule().fill(Color.primary.opacity(effectiveColorScheme == .dark ? 0.18 : 0.10))
                        .frame(height: 32)
                }
                .id("modeFrosted")
            }
        }
        .disabled(isRunning || isPaused)
        .opacity((isRunning || isPaused) ? 0.78 : 1.0)
    }

    private var rhythmSuggestionMinutes: Int? {
        guard didLoadData, moriAutonomousEnabled, !moriQuietMode,
              mode == .countdown, !isRunning, !isPaused, !isBreakMode,
              !showDurationWheel, totalSessionSeconds == focusMinutes * 60 else { return nil }
        return FocusRhythmSuggestion.shorterMinutes(records: records,
            plannedSeconds: totalSessionSeconds, taskID: selectedTask?.id)
    }

    private func applyRhythmSuggestion(_ minutes: Int) {
        guard rhythmSuggestionMinutes == minutes else { return }
        // Deliberately leave focusMinutes and the selected task's estimate
        // unchanged. The normal finish path restores the usual plan.
        withAnimation(accessibilityReduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.82)) {
            totalSessionSeconds = minutes * 60
            remainingSeconds = totalSessionSeconds
            wheelHours = minutes / 60
            wheelMinutes = minutes % 60
        }
        hapticMediumTrigger += 1
        syncHomeWidget()
    }

    private func timerTabView(profile: DeviceLayoutProfile) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                HStack {
                    Spacer()
                }
                modeSwitcher(profile: profile).padding(.top, 6)

                ringDialSection(profile: profile)

                if showDurationWheel && mode == .countdown && !isRunning && !isPaused {
                    InlineDurationWheelCard(
                        hours: $wheelHours, minutes: $wheelMinutes, isDraggingWheel: $isDraggingWheel,
                        useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, accentColor: accentColor, l10n: l10n,
                        availableWidth: min(profile.timerControlMaxWidth, profile.visibleContentWidth),
                        onLiveChange: { newTotalMins in
                            hasConfiguredInitialDuration = true
                            let clamped = min(720, max(1, newTotalMins))
                            if newTotalMins > 720 { wheelHours = 12; wheelMinutes = 0 }
                            else if newTotalMins < 1 { wheelHours = 0; wheelMinutes = 1 }
                            totalSessionSeconds = clamped * 60; remainingSeconds = clamped * 60; focusMinutes = clamped
                            if let selectedTaskID, selectedTask != nil {
                                // Live wheel feedback is immediate; the task
                                // file is committed at the settled selection,
                                // never synchronously for each moving row.
                                pendingTimerTaskID = selectedTaskID
                                pendingTimerTaskMinutes = clamped
                                scheduleTimerTaskDurationCommit()
                            } else {
                                // Keep local digits and the ordinary choice
                                // immediate; publish only the coalesced plan.
                                rememberOrdinaryFocusPlan()
                                stageOrdinaryWheelPublication(minutes: clamped)
                            }
                        },
                        onDone: {
                            guard commitPendingTimerTaskDuration() else { return }
                            hasConfiguredInitialDuration = true
                            isDraggingWheel = false
                            if ordinaryWheelPublication.pending != nil {
                                _ = flushOrdinaryWheelPublication(explicitBoundary: true)
                            } else {
                                syncHomeWidget()
                            }
                            withAnimation(accessibilityReduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.82)) { showDurationWheel = false }
                        }
                    )
                    .frame(maxWidth: profile.timerControlMaxWidth)
                    .transition(accessibilityReduceMotion ? .identity : .asymmetric(insertion: .scale(scale: 0.90, anchor: .center).combined(with: .opacity), removal: .scale(scale: 0.92, anchor: .center).combined(with: .opacity)))
                }

                actionButtons.frame(maxWidth: profile.timerControlMaxWidth)

                if let minutes = rhythmSuggestionMinutes {
                    Button { applyRhythmSuggestion(minutes) } label: {
                        Label(l10n.rhythmSuggestionTitle(minutes), systemImage: "clock.arrow.circlepath")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1).minimumScaleFactor(0.75)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass,
                                colorScheme: effectiveColorScheme, tint: nil, interactive: true)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(SpringCapsuleStyle())
                    .accessibilityHint(l10n.rhythmSuggestionHint)
                    .accessibilityIdentifier("timer.rhythm.suggestion")
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

            }
            .padding(.top, 8)
            .padding(.horizontal, profile.horizontalMargin)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity)
        }
        .scrollDisabled(isDraggingWheel)
        .focusMainScrollMargins()
        .scrollBounceBehavior(.basedOnSize)
        .animation(.easeInOut(duration: 0.4), value: accentColor)
    }

    private func ringDialSection(profile: DeviceLayoutProfile) -> some View {
        GeometryReader { geo in
            let size = FocusCompactGeometry.dialDiameter(width: geo.size.width, height: geo.size.height,
                preferredMin: profile.dialMinSize, preferredMax: profile.dialMaxSize)
            let compact = size < profile.dialMinSize
            ZStack {
                FocusDialVisual(
                    progress: ringProgress,
                    running: isRunning && !isPaused,
                    accent: accentColor, scheme: effectiveColorScheme
                )
                VStack(spacing: selectedTask != nil && !isRunning && !isPaused ? 0 : 8) {
                    timerStatusLabel
                    if shouldShowFirstSessionPrompt {
                        VStack(spacing: 7) {
                            Text(l10n.firstSessionPromptTitle)
                                .font(.system(size: 19, weight: .semibold, design: .rounded))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.center)
                                .lineLimit(compact || timerTextSize.isAccessibilitySize ? 2 : nil)
                                .minimumScaleFactor(0.70)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(l10n.firstSessionPromptHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .lineLimit(compact || timerTextSize.isAccessibilitySize ? 3 : nil)
                                .minimumScaleFactor(0.65)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, compact ? 8 : 22)
                        .accessibilityElement(children: .combine)
                        .accessibilityActions {
                            if canAdjustDial { Button(l10n.adjustDuration, action: handleDialTap) }
                        }
                        .transition(accessibilityReduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.94)))
                    } else {
                        StandByClockDigits(text: formatClock(displayedSeconds), countsDown: mode == .countdown,
                            isDraggingWheel: isDraggingWheel, compact: compact)
                            .accessibilityIdentifier("timer.digits")
                            .accessibilityActions {
                                if canAdjustDial { Button(l10n.adjustDuration, action: handleDialTap) }
                            }
                            .padding(.horizontal, compact ? 8 : 18)
                            .transition(accessibilityReduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .frame(maxWidth: size)
                .animation(accessibilityReduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.82),
                           value: shouldShowFirstSessionPrompt)
            }
            .frame(width: size, height: size)
            // Set the hit shape BEFORE adding the outer alignment frame.
            // Empty horizontal margins must not adjust the timer.
            .contentShape(Circle())
            .onTapGesture(perform: handleDialTap)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: profile.dialMaxSize + 12)
    }

    private var canAdjustDial: Bool { mode == .countdown && !isRunning && !isPaused && !isBreakMode }

    private func handleDialTap() {
        if confirmEndInline { pendingEndSessionID = nil; return }
        guard canAdjustDial else { return }
        let baseMins = max(1, totalSessionSeconds / 60)
        wheelHours = baseMins / 60; wheelMinutes = baseMins % 60
        if showDurationWheel {
            guard commitPendingTimerTaskDuration() else { return }
            _ = flushOrdinaryWheelPublication(explicitBoundary: true)
        }
        withAnimation(accessibilityReduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.82)) {
            showDurationWheel.toggle()
        }
    }

    @ViewBuilder private var timerStatusLabel: some View {
        if !isRunning && !isPaused, let task = selectedTask {
            // The existing status slot identifies the selected task; the
            // only extra action is a real, idle-only clear selection.
            Button(action: unlinkIdleTask) {
                HStack(spacing: 5) {
                    Text(task.title).privacySensitive().lineLimit(1).minimumScaleFactor(0.75)
                    Image(systemName: "xmark.circle.fill").font(.system(size: 14, weight: .medium))
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(minHeight: 44)
                .padding(.horizontal, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(l10n.unlinkSelectedTask)
            .accessibilityValue(appRedactionReasons.contains(.privacy) ? "" : task.title)
            .accessibilityIdentifier("timer.status")
        } else if (isRunning || isPaused), activeSessionTaskID != nil, !isBreakMode {
            Text(statusSubtitle + " · " + activeSessionTaskTitle)
                .privacySensitive()
                .font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.75).padding(.horizontal, 10)
                .accessibilityIdentifier("timer.status")
        } else {
            Text(statusSubtitle).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                .accessibilityIdentifier("timer.status")
        }
    }

    private var statusSubtitle: String {
        if isBreakMode { return l10n.resting }
        if isPaused { return l10n.paused }
        if isRunning { return l10n.focusing }
        return l10n.readyFocus
    }

    private var actionButtons: some View {
        GeometryReader { geo in
            let settledSpacing = FocusLiquidGlassFusion.spacing
            let fullWidth: CGFloat = geo.size.width
            let halfWidth: CGFloat = max(0, (fullWidth - settledSpacing) / 2)
            let isActive: Bool = isRunning || isPaused
            let primaryWidth: CGFloat = isActive ? halfWidth : fullWidth
            let primaryIconSpacing: CGFloat = isActive ? 6 : 8
            let secondaryTint: Color? = confirmEndInline ? Color.red : nil
            let secondaryFg: Color = confirmEndInline
                ? focusSurfaceForeground(for: Color.red, useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme)
                : focusReadableAccent(for: Color.red, colorScheme: effectiveColorScheme)
            let secondaryAlpha: Double = isActive ? 1.0 : 0.0
            let secondaryOffsetX: CGFloat = isActive ? 0 : -16
            ZStack(alignment: .leading) {
                HStack {
                    Spacer(minLength: 0)
                    Button { handleEndButtonTap() } label: {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 6) {
                                Image(systemName: confirmEndInline ? "checkmark" : "stop.fill")
                                Text(confirmEndInline ? l10n.confirmEnd : l10n.end).fontWeight(.semibold).lineLimit(1)
                            }.fixedSize(horizontal: true, vertical: false)
                            Text(confirmEndInline ? l10n.confirmEnd : l10n.end)
                                .fontWeight(.semibold).lineLimit(1)
                            Image(systemName: confirmEndInline ? "checkmark" : "stop.fill")
                        }
                        .foregroundStyle(secondaryFg).opacity(secondaryAlpha)
                        .frame(width: halfWidth, height: 54)
                        .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, tint: secondaryTint, interactive: true)
                        .clipShape(Capsule()).contentShape(Capsule())
                    }
                    .buttonStyle(SpringCapsuleStyle())
                    .accessibilityLabel(confirmEndInline ? l10n.confirmEnd : l10n.end)
                    .accessibilityIdentifier("timer.end")
                    .adaptiveGlassID("secondaryAction", in: actionMorphNamespace, useLiquidGlass: useLiquidGlass)
                    .opacity(secondaryAlpha).offset(x: secondaryOffsetX)
                    .allowsHitTesting(isActive).accessibilityHidden(!isActive)
                }.zIndex(1)
                Button {
                    if isActive {
                        togglePauseResume()
                    } else if shouldShowFirstSessionPrompt {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { showDurationWheel = true }
                    } else {
                        startSession()
                    }
                } label: {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: primaryIconSpacing) {
                            Image(systemName: primaryActionIcon).font(.system(size: 14, weight: .semibold))
                                .contentTransition(.symbolEffect(.replace))
                            Text(primaryActionTitle).font(.system(size: 16, weight: .semibold, design: .rounded)).lineLimit(1)
                                .contentTransition(.opacity)
                        }.fixedSize(horizontal: true, vertical: false)
                        Text(primaryActionTitle).font(.system(size: 16, weight: .semibold, design: .rounded)).lineLimit(1)
                        Image(systemName: primaryActionIcon).font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(focusSurfaceForeground(for: accentColor, useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme))
                    .frame(width: primaryWidth, height: 54)
                    .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, tint: accentColor, interactive: true)
                    .clipShape(Capsule()).contentShape(Capsule())
                }
                .buttonStyle(SpringCapsuleStyle())
                .accessibilityLabel(primaryActionTitle)
                .accessibilityIdentifier("timer.primary")
                .adaptiveGlassID("primaryAction", in: actionMorphNamespace, useLiquidGlass: useLiquidGlass)
                .zIndex(2)
            }
        }
        .adaptiveGlassContainer(useLiquidGlass: useLiquidGlass, spacing: FocusLiquidGlassFusion.spacing)
        .frame(height: 54)
    }

    private func handleEndButtonTap() {
        guard scenePhase == .active, selectedTab == .timer, isRunning || isPaused,
              let session = activeSessionIdentity else { return }
        if let blocked = blockedLocalCompletion {
            finishSession(completedNaturally: blocked.completedNaturally)
            return
        }
        handleWidgetCommand()
        guard activeSessionIdentity == session, isRunning || isPaused else { return }
        if pendingEndSessionID == session {
            // A countdown may have ended naturally between the two taps.
            // Refresh elapsed time before storing a manual completion.
            syncTimerWithClock()
            guard activeSessionIdentity == session, isRunning || isPaused else { return }
            finishSession(completedNaturally: false)
        } else {
            hapticWarningTrigger += 1
            withAnimation(accessibilityReduceMotion ? nil : .easeOut(duration: 0.18)) {
                pendingEndSessionID = session
            }
        }
    }

    private func greetingSymbol(hour: Int) -> String {
        switch hour {
        case 5..<12: return "sunrise.fill"
        case 12..<18: return "sun.max.fill"
        case 18..<23: return "sunset.fill"
        default: return "moon.stars.fill"
        }
    }

    private func greetingTint(hour: Int) -> Color {
        switch hour {
        case 5..<12: return .orange
        case 12..<18: return .yellow
        case 18..<23: return .indigo
        default: return .purple
        }
    }

    private func readinessTabView(profile: DeviceLayoutProfile, isPushed: Bool = false) -> some View {
        let hour = Calendar.current.component(.hour, from: Date())
        return ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    Image(systemName: greetingSymbol(hour: hour))
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(greetingTint(hour: hour))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(greetingTint(hour: hour).opacity(0.14)))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(l10n.greetingTitle(hour: hour))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(l10n.greetingSubtitle(hour: hour))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
                .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                ReadinessCard(
                    snapshot: liveHealthReadiness,
                    healthReasons: healthKitEnabled ? healthKit.currentReadinessReasons : nil,
                    manualLevel: manualReadiness,
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: effectiveColorScheme,
                    accentColor: accentColor,
                    l10n: l10n,
                    onApplySuggestion: { mins in
                        // Recheck on actual tap: a stale pre-midnight card
                        // cannot start an obsolete health-derived plan.
                        let currentMinutes = manualReadiness.map { level in
                            switch level { case .low: return 8; case .moderate: return 25; case .high: return 45 }
                        } ?? liveHealthReadiness?.recommendedFocusMinutes
                        guard currentMinutes == mins else { return }
                        handleWidgetCommand()
                        guard !isRunning, !isPaused, commitPendingTimerTaskDuration() else { return }
                        hasConfiguredInitialDuration = true
                        isBreakMode = false
                        mode = .countdown
                        totalSessionSeconds = mins * 60
                        remainingSeconds = mins * 60
                        wheelHours = mins / 60
                        wheelMinutes = mins % 60
                        focusMinutes = mins
                        selectTab(.timer)
                        startSession()
                    },
                    onUseOriginal: {
                        manualReadinessRaw = ""
                        selectTab(.timer)
                    },
                    onManualSelect: { level in
                        manualReadinessRaw = level?.rawValue ?? ""
                        hapticMediumTrigger += 1
                    }
                )

                taskInsightsCard(records: records)
            }
            .padding(.top, isPushed ? 16 : 8)
            .padding(.horizontal, profile.horizontalMargin)
            .padding(.bottom, isPushed ? 28 : 12)
            .frame(maxWidth: profile.contentMaxWidth).frame(maxWidth: .infinity)
        }
        .focusMainScrollMargins()
        .scrollBounceBehavior(.basedOnSize)
    }

    private func statMetricColumn(label: String, value: String) -> some View {
        VStack(spacing: 6) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func statsRangeLabel(_ range: StatsRange) -> String {
        switch range {
        case .day: return l10n.statsDay
        case .week: return l10n.statsWeek
        case .month: return l10n.statsMonth
        }
    }

    private func taskInsightsCard(records source: [SessionRecord]) -> some View {
        let aggregate = FocusInsightsPolicy.taskSummaries(insightSamples(source))
        let summaries = aggregate.groups
        let unassignedCount = aggregate.unassignedCount

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Text(l10n.taskInsightsTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
            }

            if summaries.isEmpty && unassignedCount == 0 {
                Text(l10n.taskInsightsEmpty)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(summaries.prefix(4)) { summary in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(Color(hex: summary.colorHex) ?? accentColor)
                            .frame(width: 7, height: 7)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(summary.title)
                                .privacySensitive()
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text(l10n.taskSessionCount(summary.sessionCount))
                                .privacySensitive()
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        Text(l10n.formatShortDuration(summary.totalSeconds))
                            .privacySensitive()
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.primary)
                    }
                }
                if unassignedCount > 0 {
                    Divider().opacity(0.35)
                    HStack {
                        Text(l10n.unlinkedFocus)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(l10n.taskSessionCount(unassignedCount))
                            .privacySensitive()
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)
    }

    private func insightsBuddyEntryCard(ownsPage: Bool) -> some View {
        FocusBuddyView(
            l10n: l10n,
            action: moriBehaviorFrame.action,
            motionIntensity: moriBehaviorFrame.motionIntensity,
            isActive: ownsPage && scenePhase == .active && selectedTab == .timeline && (!moriSourceHidden || moriSourcePreparing),
            isFocusActive: isRunning && !isBreakMode,
            prefersReducedCadence: true,
            chatPhase: moriChatPhase,
            energyBand: MoriBehaviorEngine.energyBand(for: moriPresentationState),
            appearance: moriAppearance,
            onInteract: { _ in
                interactWithMori()
                openMoriSpace()
            },
            captureTransitionSource: ownsPage,
            onFirstFrameReady: {
                if ownsPage && moriSourcePreparing { moriSourceFrameReady = true }
            }
        )
        .frame(width: 150, height: 134)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .opacity(moriSourceHidden ? 0 : 1)

        .accessibilityLabel(l10n.assistantLabel)
        .accessibilityHint(l10n.assistantTouchHint)
        .accessibilityIdentifier("mori.insights.orb")
    }

    @ViewBuilder
    private func timelineDestination(_ route: TimelineRoute, profile: DeviceLayoutProfile) -> some View {
        switch route {
        case .readiness:
            readinessTabView(profile: profile, isPushed: true)
                .background { pageBackdrop }
                .navigationTitle(l10n.tabTitle(.readiness))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(.visible, for: .navigationBar)
        }
    }

    private func timelineOverviewView(profile: DeviceLayoutProfile, ownsPage: Bool) -> some View {
        let rangeRecords = filteredStatsRecords
        let innerWidth = max(0, profile.visibleContentWidth - 32)
        let compact = innerWidth < 240 || timerTextSize.isAccessibilitySize
        return List {
            Section {
                insightsBuddyEntryCard(ownsPage: ownsPage)
                    .buttonStyle(.plain)
                    .focusListCell()
            }
            Section {
                // Card 3: Focus Duration Distribution with Day / Week / Month
                VStack(spacing: 14) {
                    statsDistributionHeader(compact: compact)
                    if compact {
                        Picker(l10n.statsDistributionTitle, selection: $statsRange) {
                            ForEach(StatsRange.allCases) { r in Text(statsRangeLabel(r)).tag(r) }
                        }
                        .pickerStyle(.menu)
                        .accessibilityIdentifier("stats.range")
                        .id("\(appLanguage.rawValue)-stats-range")
                    } else {
                        Picker("", selection: $statsRange) {
                            ForEach(StatsRange.allCases) { r in Text(statsRangeLabel(r)).tag(r) }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("stats.range")
                        .id("\(appLanguage.rawValue)-stats-range")
                    }

                    switch statsRange {
                    case .day:
                        if rangeRecords.isEmpty { statsEmptyState }
                    case .week:
                        statsWeekList(compact: compact)
                    case .month:
                        statsMonthCalendar(availableWidth: innerWidth)
                    }
                }
                .padding(16)
                .containerShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                .background {
                    // The visible date control is the navigation source, not an
                    // empty background that may have no renderable snapshot.
                    Color.clear
                        .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .buttonStyle(.plain)
                .focusListCell()
            }

            if statsRange == .day && !rangeRecords.isEmpty {
                statsRecordRows(date: statsAnchorDate, rowAvailableWidth: profile.visibleContentWidth)
            }

            Section {
                hourlyBarChartCard(availableWidth: innerWidth)
                    .buttonStyle(.plain)
                    .focusListCell()
            }
        }
        .focusCardList(maxWidth: profile.contentMaxWidth)
        .scrollDisabled(false)
        .focusMainScrollMargins()
        .scrollBounceBehavior(.always, axes: .vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func statsDistributionHeader(compact: Bool) -> some View {
        let headerLayout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 8))
        return headerLayout {
            Text(l10n.statsDistributionTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(compact ? nil : 1)
            if statsRange == .day {
                Button {
                    openStatsDayDetail(statsAnchorDate)
                } label: {
                    Text(statsRangeDateLabel)
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focusInsightNavigationSource(Calendar.current.startOfDay(for: statsAnchorDate),
                                              in: statsDetailNamespace, enabled: !accessibilityReduceMotion, cornerRadius: 12)
                .accessibilityHint(l10n.statsDayDetailHint)
                .accessibilityIdentifier("insights.day.detail")
            } else {
                Text(statsRangeDateLabel)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                    .lineLimit(1)
            }
            if !compact { Spacer(minLength: 4) }
            HStack(spacing: 8) {
            Button { shiftStatsAnchor(-1) } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 18, height: 18)
                .contentShape(Circle())
            }
            .modifier(FocusNativeCircularButtonStyle(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme))
            .accessibilityLabel(l10n.previousPeriod)
            Button { shiftStatsAnchor(1) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(canShiftStatsForward ? 1.0 : 0.3))
                    .frame(width: 18, height: 18)
                .contentShape(Circle())
            }
            .modifier(FocusNativeCircularButtonStyle(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme))
            .accessibilityLabel(l10n.nextPeriod)
            .disabled(!canShiftStatsForward)
            }
        }
    }

    private var statsEmptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "clock")
                .font(.system(size: 30))
                .foregroundStyle(.secondary.opacity(0.55))
            Text(l10n.emptyRangeHint)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }

    private func statsWeekList(compact: Bool) -> some View {
        let rowLayout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        let dates = statsWeekDates
        let maxTotal = max(1, dates.map { date in
            records(on: date).reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) }
        }.max() ?? 1)
        return VStack(spacing: 7) {
            ForEach(dates, id: \.self) { date in
                let dayRecords = records(on: date)
                let total = dayRecords.reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) }
                let selected = selectedStatsDetailDate.map { Calendar.current.isDate($0, inSameDayAs: date) } ?? false
                Button {
                    openStatsDayDetail(date)
                } label: {
                    rowLayout {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(date.formatted(.dateTime.weekday(.abbreviated).locale(currentLocale)))
                                .font(.caption.weight(selected ? .bold : .medium))
                                .foregroundStyle(selected ? focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme) : Color.secondary)
                                .lineLimit(compact ? nil : 1)
                            Text(date.formatted(.dateTime.month(.twoDigits).day(.twoDigits).locale(currentLocale)))
                                .font(.system(size: timerTextSize.isAccessibilitySize ? weeklyAccessibleDateSize : 10,
                                              weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.tertiary)
                                .lineLimit(compact ? nil : 1)
                        }
                        .frame(width: compact ? nil : 52, alignment: .leading)

                        FocusInsightBar(ratio: Double(total) / Double(maxTotal),
                                        direction: .horizontal, tint: accentColor)
                            .frame(height: 9)
                            .frame(height: 20)

                        Text(total > 0 ? l10n.formatShortDuration(total) : "—")
                            .font(.system(size: timerTextSize.isAccessibilitySize ? weeklyAccessibleDurationSize : 11,
                                          weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(total > 0 ? focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme) : Color.secondary)
                            .lineLimit(compact ? nil : 1)
                            .minimumScaleFactor(compact ? 1 : 0.75)
                            .frame(width: compact ? nil : 58, alignment: compact ? .leading : .trailing)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .frame(minHeight: 44)
                    .background {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.primary.opacity(selected ? 0.045 : 0))
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(SpringCapsuleStyle(shape: Rectangle(), pressedScale: 0.98))
                .focusInsightNavigationSource(Calendar.current.startOfDay(for: date),
                                              in: statsDetailNamespace, enabled: !accessibilityReduceMotion, cornerRadius: 12)
                .accessibilityLabel("\(date.formatted(.dateTime.weekday(.wide).month().day().locale(currentLocale))) · \(l10n.formatShortDuration(total)) · \(l10n.taskSessionCount(dayRecords.count))")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .adaptiveGlassContainer(useLiquidGlass: useLiquidGlass, spacing: 6)
    }

    private func statsMonthCalendar(availableWidth: CGFloat) -> some View {
        var calendar = Calendar.current
        calendar.locale = currentLocale
        let weekdaySymbols = calendar.shortStandaloneWeekdaySymbols
        let splitIndex = calendar.firstWeekday - 1
        let orderedSymbols = Array(weekdaySymbols[splitIndex...]) + Array(weekdaySymbols[..<splitIndex])
        let calendarWidth = FocusCompactGeometry.calendarWidth(available: availableWidth,
            accessibilityText: timerTextSize.isAccessibilitySize)
        let gap = FocusCompactGeometry.calendarGap(available: availableWidth,
            accessibilityText: timerTextSize.isAccessibilitySize)
        let columns = Array(repeating: GridItem(.flexible(), spacing: gap), count: 7)
        let dayDiameter = timerTextSize.isAccessibilitySize ? min(56, max(34, calendarDigitSize * 1.75)) : 34
        let rowHeight = max(46, dayDiameter + 12)
        let grid = VStack(spacing: 10) {
            LazyVGrid(columns: columns, spacing: 7) {
                ForEach(Array(orderedSymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
                ForEach(Array(statsMonthCalendarCells.enumerated()), id: \.offset) { _, cellDate in
                    if let date = cellDate {
                        let dayRecords = records(on: date)
                        let total = dayRecords.reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) }
                        let isSelected = selectedStatsDetailDate.map { calendar.isDate($0, inSameDayAs: date) } ?? false
                        let isToday = calendar.isDateInToday(date)
                        let dayRole = FocusCalendarDayRole.resolve(selected: isSelected, today: isToday, hasRecords: !dayRecords.isEmpty)
                        Button {
                            openStatsDayDetail(date)
                        } label: {
                            VStack(spacing: 4) {
                                Text("\(calendar.component(.day, from: date))")
                                    .font(.system(size: timerTextSize.isAccessibilitySize ? calendarDigitSize : 13,
                                                  weight: isSelected ? .bold : .medium, design: .rounded))
                                    .lineLimit(1).minimumScaleFactor(0.70)
                                    .foregroundStyle(dayRole == .selected
                                        ? focusContrastForeground(for: accentColor, colorScheme: effectiveColorScheme)
                                        : (dayRole == .recorded ? focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme) : Color.primary))
                                    .frame(width: dayDiameter, height: dayDiameter)
                                    .background {
                                        if dayRole == .selected {
                                            Circle().fill(accentColor)
                                        } else if dayRole == .recorded {
                                            Circle().fill(accentColor.opacity(effectiveColorScheme == .dark ? 0.17 : 0.09))
                                        }
                                        // Unrecorded days have no decorative ring or fill.
                                    }
                                    .overlay {
                                        if isToday && dayRole != .selected {
                                            Circle().strokeBorder(Color.primary.opacity(0.22), lineWidth: 1)
                                        }
                                    }
                                    // The real visible date circle (not its
                                    // oversized transparent grid cell) is
                                    // the native source in both directions.
                                    .focusInsightNavigationSource(Calendar.current.startOfDay(for: date),
                                        in: statsDetailNamespace, enabled: !accessibilityReduceMotion,
                                        cornerRadius: dayDiameter / 2)
                                HStack(spacing: 2) {
                                    ForEach(0..<min(dayRecords.count, 3), id: \.self) { _ in
                                        Circle()
                                            .fill(isSelected ? accentColor : (total > 0 ? accentColor : Color.clear))
                                            .frame(width: 3, height: 3)
                                    }
                                    if dayRecords.count > 3 {
                                        Text("+")
                                            .font(.system(size: 7, weight: .bold))
                                            .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                                    }
                                }
                                .frame(height: 5)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: rowHeight)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(SpringCapsuleStyle(shape: Rectangle(), pressedScale: 0.96))
                        .accessibilityLabel("\(date.formatted(.dateTime.year().month(.wide).day().weekday(.wide).locale(currentLocale))) · \(l10n.taskSessionCount(dayRecords.count)) · \(l10n.formatShortDuration(total))")
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    } else {
                        Color.clear.frame(height: rowHeight)
                    }
                }
            }
        }
        // Never squeeze seven independent days into tiny targets. Keep
        // weekday and day columns in one scrollable calendar, not a list.
        return Group {
            if calendarWidth > availableWidth {
                ScrollView(.horizontal, showsIndicators: false) {
                    grid.frame(width: calendarWidth)
                }
            } else {
                grid
            }
        }
    }

    @ViewBuilder
    private func statsRecordRows(date: Date, rowAvailableWidth: CGFloat) -> some View {
        // Same adaptive row breakpoint as the existing task board. Normal
        // rows retain their positions; a constrained title/date/duration gets
        // its own vertical space instead of being squeezed under the time.
        let stacked = FocusCompactGeometry.compactControls(width: rowAvailableWidth,
            accessibilityText: timerTextSize.isAccessibilitySize, minimum: 250)
        let summaryLayout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 10))
        ForEach(records(on: date)) { rec in
            Section {
                let linkedTask = rec.taskTitleSnapshot ?? tasks.first(where: { $0.id == rec.taskID })?.title
                let rowLabel = [rec.title, rec.completedAt.formatted(.dateTime.hour().minute().locale(currentLocale)),
                                l10n.modeLabel(rec.mode), linkedTask != rec.title ? (linkedTask ?? "") : "",
                                l10n.formatShortDuration(rec.durationSeconds)]
                    .filter { !$0.isEmpty }.joined(separator: ", ")
                NativeSwipeRow(
                    rowKey: "rec_\(rec.id.uuidString)",
                    rowAccessibilityLabel: rowLabel,
                    privacyAccessibilityLabel: l10n.statsHistoryTitle,
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: effectiveColorScheme,
                    l10n: l10n,
                    onTapCard: nil,
                    onComplete: nil,
                    onEdit: nil,
                    completeTitle: l10n.done,
                    onConfirmDelete: { deleteRecord(rec.id) }
                ) {
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(hex: rec.colorHex) ?? accentColor)
                            .frame(width: 4, height: 38)
                        summaryLayout {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(rec.title)
                                    .privacySensitive()
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(stacked ? nil : 1)
                                Text("\(rec.completedAt.formatted(.dateTime.hour().minute().locale(currentLocale))) · \(l10n.modeLabel(rec.mode))")
                                    .privacySensitive()
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(stacked ? nil : 1)
                                if let taskName = rec.taskTitleSnapshot ?? tasks.first(where: { $0.id == rec.taskID })?.title, taskName != rec.title {
                                    Text(taskName)
                                        .privacySensitive()
                                        .font(.caption2)
                                        .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                                        .lineLimit(stacked ? nil : 1)
                                }
                            }
                            if !stacked { Spacer() }
                            Text(l10n.formatShortDuration(rec.durationSeconds))
                                .privacySensitive()
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                                .lineLimit(stacked ? nil : 1)
                                .layoutPriority(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }

            }
        }
    }

    @ViewBuilder
    private func legacyStatsEdgeReturn<Content: View>(_ content: Content) -> some View {
        if #available(iOS 18.0, *) {
            // The native zoom presentation owns its interactive gesture. A
            // second simultaneous full-page drag competed with its cancel /
            // dismissal and retargeted the same sheet in the recording.
            content
        } else {
            content.simultaneousGesture(DragGesture(minimumDistance: 20, coordinateSpace: .local)
                .onEnded { value in
                    guard value.startLocation.x <= 22,
                          value.translation.width > 72,
                          value.translation.width > abs(value.translation.height) * 1.35 else { return }
                    statsDetailRoute = nil
                })
        }
    }

    private func statsDayPresentation(date: Date) -> some View {
        // The same system sheet + matched transition source/destination used
        // by New Task. No duplicate card, cropped overlay or whole-page fade.
        let surface = GeometryReader { geometry in
            let profile = DeviceLayoutProfile.resolve(width: geometry.size.width, height: geometry.size.height,
                                                      hSize: horizontalSizeClass)
            let frost = FocusPhysicalEdgeFrost.resolve(topSafe: geometry.safeAreaInsets.top,
                bottomSafe: geometry.safeAreaInsets.bottom, keyboardFocused: false, bottomControl: true)
            let nativeFrost = focusUsesNativeScrollFrost(wallpaper: currentWallpaperSample)
            let header = statsDetailHeader(date: date, profile: profile)
                .equalChromeInsets(profile.horizontalMargin, column: profile.contentMaxWidth)
                .fixedSize(horizontal: false, vertical: true)
            let detail = statsDayDetailScreen(date: date, profile: profile)
                .environment(\.focusChromeMargins, FocusChromeMargins(horizontal: profile.horizontalMargin))
                .contentMargins(.top, 12, for: .scrollContent)
                .contentMargins(.bottom, 8, for: .scrollContent)
                .modifier(FocusScrollCoverageObserver(enabled: !nativeFrost, onChange: { detailScrollCoverage = $0 }))
                .focusExteriorScrollEdgesOnly(native: nativeFrost)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            ZStack {
                if #available(iOS 26.0, *), nativeFrost {
                    detail.safeAreaBar(edge: .top, spacing: 0) { header }
                } else {
                    VStack(spacing: 0) {
                        header
                        detail
                    }
                }
                if !nativeFrost && (detailScrollCoverage.showsTopMaterial || currentWallpaperSample != nil) && frost.top > 0 {
                    FocusFloatingChromeFrost(top: true, coverage: detailScrollCoverage.top)
                        .frame(height: frost.top)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .ignoresSafeArea(.container, edges: .top)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if !nativeFrost && (detailScrollCoverage.showsBottomMaterial || currentWallpaperSample != nil) && frost.bottom > 0 {
                    FocusFloatingChromeFrost(top: false, coverage: detailScrollCoverage.bottom)
                        .frame(height: frost.bottom)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .ignoresSafeArea(.container, edges: .bottom)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
        }
        // A single native presentation background shares the window image
        // coordinates. Do not put a second independently cropped photo card
        // inside the system's moving rounded sheet.
        .presentationBackground { pageBackdrop }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityAction(.escape) { statsDetailRoute = nil }
        .environment(\.locale, currentLocale)
        .preferredColorScheme(effectivePreferredColorScheme)
        .tint(accentColor)
        return legacyStatsEdgeReturn(surface)
    }
    private func statsDetailBackControl() -> some View {
        Button { statsDetailRoute = nil } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 18, height: 18)
            .contentShape(Circle())
        }
        .modifier(FocusNativeCircularButtonStyle(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme))
        .accessibilityLabel(l10n.secondaryBackLabel)
        .accessibilityIdentifier("insights.detail.back")
    }

    @ViewBuilder private func statsDetailHeader(date: Date, profile: DeviceLayoutProfile) -> some View {
        let title = Text(date.formatted(.dateTime.month(.abbreviated).day().locale(currentLocale)))
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.primary)
        if FocusCompactGeometry.compactControls(width: profile.visibleContentWidth,
            accessibilityText: timerTextSize.isAccessibilitySize, minimum: 220) {
            HStack(spacing: 8) {
                statsDetailBackControl()
                title.lineLimit(timerTextSize.isAccessibilitySize ? 2 : 1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            ZStack {
                title.lineLimit(1)
                HStack {
                    statsDetailBackControl()
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func statsDayDetailScreen(date: Date, profile: DeviceLayoutProfile) -> some View {
        let dayRecords = records(on: date)
        let total = dayRecords.reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) }
        let compact = FocusCompactGeometry.compactControls(width: max(0, profile.visibleContentWidth - 32),
            accessibilityText: timerTextSize.isAccessibilitySize, minimum: 180)
        let summaryLayout = compact
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5)) : AnyLayout(HStackLayout(spacing: 8))
        return List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(date.formatted(.dateTime.year().month(.wide).day().weekday(.wide).locale(currentLocale)))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)
                    summaryLayout {
                        Label(l10n.taskSessionCount(dayRecords.count), systemImage: "timer")
                        if !compact { Spacer() }
                        Text(l10n.formatShortDuration(total))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(16)
                .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                .focusListCell()
            }
            Section {
                Text(l10n.statsDetailSectionTitle)
                    .accessibilityIdentifier("insights.detail.records")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
                    .focusListCell()
            }
            if dayRecords.isEmpty {
                Section {
                    statsEmptyState
                        .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)
                        .focusListCell()
                }
            } else {
                statsRecordRows(date: date, rowAvailableWidth: profile.visibleContentWidth)
            }
        }
        .focusCardList(maxWidth: profile.contentMaxWidth)
        .scrollDisabled(false)
        .scrollBounceBehavior(.always, axes: .vertical)
    }

    private func hourlyBarChartCard(availableWidth: CGFloat) -> some View {
        let bins = monthlyCompletionBins
        let maxSeconds = max(1, bins.map(\.seconds).max() ?? 1)
        let hasData = bins.contains(where: { $0.seconds > 0 })
        let compact = FocusCompactGeometry.compactControls(width: availableWidth,
            accessibilityText: timerTextSize.isAccessibilitySize, minimum: 240)
        let heading = compact ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))
        let labelSize: CGFloat = timerTextSize.isAccessibilitySize ? hourlyAccessibleLabelSize : 10
        return VStack(alignment: .leading, spacing: 14) {
            heading {
                Text(l10n.statsHourlyTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(compact ? nil : 1)
                    .minimumScaleFactor(0.85)
                Text(statsMonthLabel)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                    .lineLimit(1)
                if !compact { Spacer(minLength: 4) }
            }

            if hasData {
                // SwiftUI tests the measured intrinsic twelve-column chart
                // first. Only actual overflow chooses the existing scroll.
                ViewThatFits(in: .horizontal) {
                    hourlyChartColumns(bins: bins, maxSeconds: maxSeconds, labelSize: labelSize, compact: compact)
                    ScrollView(.horizontal, showsIndicators: false) {
                        hourlyChartColumns(bins: bins, maxSeconds: maxSeconds, labelSize: labelSize, compact: compact)
                    }
                    .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                }
                HStack {
                    Spacer()
                    Text(l10n.formatExactDuration(FocusInsightsPolicy.sumSeconds(bins.map(\.seconds))))
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 28))
                        .foregroundStyle(.secondary.opacity(0.5))
                    Text(l10n.statsEmptyMonth)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            }
        }
        .padding(16)
        .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)
    }

    private func hourlyChartColumns(bins: [FocusCompletionHourBin], maxSeconds: Int,
                                    labelSize: CGFloat, compact: Bool) -> some View {
        FocusHourlyColumnsLayout(labelSize: labelSize, compact: compact) {
                ForEach(bins, id: \.hour) { bin in
                    let ratio = Double(bin.seconds) / Double(maxSeconds)
                    let isPeak = bin.seconds > 0 && bin.seconds == maxSeconds
                    VStack(spacing: 6) {
                        Text(bin.seconds > 0 ? l10n.formatShortDuration(bin.seconds) : "")
                            .font(.system(size: labelSize, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(isPeak ? focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme) : Color.secondary)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .frame(minHeight: max(14, labelSize * 1.35))
                        FocusInsightBar(ratio: ratio, direction: .vertical,
                                        tint: isPeak ? accentColor : accentColor.opacity(0.42))
                            .frame(maxWidth: 20).frame(height: 112)
                        Text(l10n.statsHourLabel(bin.hour))
                            .font(.system(size: labelSize, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(l10n.completionHourRange(bin.hour))
                    .accessibilityValue(l10n.formatExactDuration(bin.seconds))
                }
            }
            .padding(.vertical, 4)
    }

    private func makeFocusDataExportDocument() throws -> FocusDataExportDocument {
        guard scenePhase == .active, selectedTab == .settings, !showMoriSpace, !moriWaveIsActive else {
            throw FocusRecordStore.StorageError.incompleteExport
        }
        // Read the actual saved collections on the serialized app process;
        // a partial/unreadable source is not an empty or complete export.
        // Neither load migrates nor cleans any files for this export.
        // Decode only the portable allowlisted fields directly from the
        // actual saved bytes. In particular, do not decode the mixed legacy
        // stateRaw, an optional old task's missing createdAt, or other
        // private domains just to construct an export.
        let sessions = try FocusRecordStore.live().verifiedValuesForExport(FocusPortableDataExport.Session.self)
        let taskRows = try FocusRecordStore.taskBoard().verifiedValuesForExport(FocusPortableDataExport.Task.self)
        let portable = FocusPortableDataExport(exportedAt: Date(), focusRecords: sessions, tasks: taskRows)
        return FocusDataExportDocument(bytes: try portable.encoded())
    }

    private func privacyDataDisclosure(ownsPage: Bool) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 12) {
                Text(l10n.privacyLocalRecords)
                Text(l10n.privacyRecoveryCopies)
                Text(l10n.moriOfflineHint)
                if let recipient = try? MoriAIService.normalizedChatURL(endpoint: resolvedMoriAIEndpoint) {
                    Text(l10n.moriAIConsentDialogMessage(endpoint: recipient.absoluteString))
                } else {
                    Text(l10n.moriInvalidEndpoint)
                }
                // The same complete history-scope text is already next
                // to the actual clear control in this Settings section.
                Text(l10n.healthPermissionIntroMessage)
                Text(l10n.privacyHealthControl)
                FocusDataExportControl(l10n: l10n,
                    active: ownsPage && scenePhase == .active && selectedTab == .settings && !showMoriSpace && !moriWaveIsActive,
                    prepare: makeFocusDataExportDocument)
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 8)
        } label: {
            Text(l10n.privacyDataTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .frame(minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier("settings.privacy.data")
    }

#if canImport(UIKit)
    @ViewBuilder
    private func settingsBackgroundPhotoGrid(availableWidth: CGFloat) -> some View {
        let usable = max(0, availableWidth - 32)
        let count = FocusCompactGeometry.photoColumns(available: usable,
            accessibilityText: timerTextSize.isAccessibilitySize)
        let cellWidth = FocusCompactGeometry.photoCellWidth(available: usable, columns: count)
        let compactSeparate = cellWidth < 88
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: count)
        if !bgGalleryReady {
            HStack {
                Text(l10n.bgPhotoIndexUnavailable).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Button(l10n.recordStorageRetry, action: loadBackgroundGalleryIfNeeded)
                    .font(.caption.weight(.semibold)).frame(minWidth: 44, minHeight: 44)
                    .buttonStyle(.plain)
            }.padding(.horizontal, 16)
        }
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(savedBgImages) { item in
                let index = (savedBgImages.firstIndex(where: { $0.id == item.id }) ?? 0) + 1
                backgroundPhotoCell(item, index: index, separateDelete: compactSeparate)
            }
            if bgGalleryReady && savedBgImages.count < maxSavedBgImages {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    VStack(spacing: 3) {
                        Image(systemName: "plus").font(.system(size: 14, weight: .semibold))
                        Text(l10n.addPhoto).font(.system(size: 11, weight: .semibold))
                    }.foregroundStyle(.primary).frame(height: 56).frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous).fill(Color.primary.opacity(0.10)))
                    .overlay(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous).strokeBorder(Color.primary.opacity(0.16), lineWidth: 0.75))
                    .contentShape(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous))
                }.buttonStyle(SpringCapsuleStyle(shape: RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous)))
            }
        }.padding(.horizontal, 16)
    }

    @ViewBuilder
    private func backgroundPhotoCell(_ item: SavedBgImageItem, index: Int, separateDelete: Bool) -> some View {
        if separateDelete {
            // When even one tile is too narrow for the two disjoint touch
            // zones, use two actual controls, not an overlapping xmark.
            VStack(spacing: 4) {
                backgroundPhotoSelection(item, index: index)
                backgroundPhotoDelete(item, index: index, separate: true)
            }
        } else {
            ZStack(alignment: .topTrailing) {
                backgroundPhotoSelection(item, index: index)
                backgroundPhotoDelete(item, index: index, separate: false)
            }
        }
    }

    private func backgroundPhotoSelection(_ item: SavedBgImageItem, index: Int) -> some View {
        let isSelected = activeBgImageID == item.id
        let isConfirmDelete = confirmDeleteBgID == item.id
        return Button {
            confirmDeleteBgID = nil; confirmDeleteBgTask?.cancel()
            selectBackgroundPhoto(item)
        } label: {
            Group {
                if let thumb = bgThumbnailCache[item.id] { Image(uiImage: thumb).resizable().scaledToFill() }
                else {
                    Color.primary.opacity(0.08).overlay {
                        Image(systemName: "photo").font(.system(size: 14, weight: .medium)).foregroundStyle(.secondary)
                    }
                }
            }.frame(height: 56).frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous).strokeBorder(isConfirmDelete ? Color.red : (isSelected ? accentColor : Color.primary.opacity(0.14)), lineWidth: (isSelected || isConfirmDelete) ? 2.5 : 0.75))
            .contentShape(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous))
        }.buttonStyle(SpringCapsuleStyle(shape: RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous)))
        .accessibilityLabel(l10n.backgroundPhotoLabel(index))
        .accessibilityHint(bgThumbnailCache[item.id] == nil ? l10n.bgPhotoUnavailable : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func backgroundPhotoDelete(_ item: SavedBgImageItem, index: Int, separate: Bool) -> some View {
        let isConfirmDelete = confirmDeleteBgID == item.id
        return Button { handleBgDeleteTap(item) } label: {
            Image(systemName: isConfirmDelete ? "trash.circle.fill" : "xmark.circle.fill").font(.system(size: isConfirmDelete ? 16 : 14))
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, isConfirmDelete ? Color.red : Color.black.opacity(0.55))
                .frame(width: 22, height: 22)
                .frame(width: 44, height: 44, alignment: separate ? .center : .topTrailing)
                .contentShape(Rectangle())
        }
        .offset(x: separate ? 0 : 6, y: separate ? 0 : -6)
        .accessibilityLabel((isConfirmDelete ? l10n.confirmDelete : l10n.delete) + " " + l10n.backgroundPhotoLabel(index))
    }

#endif

    private func setCompletionReminderEnabled(_ enabled: Bool) {
        if enabled {
            // No setting write or system prompt before the user confirms
            // this specific local reminder and its purpose.
            showCompletionReminderIntro = true
        } else {
            completionReminderRequestID = nil
            completionReminderEnabled = false
            FocusCompletionNotificationCoordinator.reconcile()
        }
    }

    private func confirmCompletionReminderPermission() {
        guard completionReminderRequestID == nil else { return }
        let requestID = UUID()
        completionReminderRequestID = requestID
        Task { @MainActor in
            let allowed = await completionNotificationManager.requestPermission()
            guard completionReminderRequestID == requestID else { return }
            completionReminderRequestID = nil
            completionReminderEnabled = allowed
            FocusCompletionNotificationCoordinator.reconcile()
        }
    }

    private var completionReminderRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: Binding(get: { completionReminderEnabled }, set: setCompletionReminderEnabled)) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.completionReminderTitle).font(.subheadline.weight(.medium))
                    Text(l10n.completionReminderHint).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .disabled(completionReminderRequestID != nil)
            .accessibilityIdentifier("settings.timer.completion-reminder")
            if completionNotificationManager.authorization == .denied || completionNotificationManager.authorization == .unavailable {
                Text(l10n.completionReminderDenied).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(l10n.completionReminderSettings) {
#if canImport(UIKit)
                    if let settings = URL(string: UIApplication.openNotificationSettingsURLString) {
                        UIApplication.shared.open(settings)
                    }
#endif
                }
                .font(.caption.weight(.semibold))
                .frame(minHeight: 44)
                .buttonStyle(.plain)
            } else if completionReminderEnabled && completionNotificationManager.authorization == .quiet {
                Text(l10n.completionReminderQuiet).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if completionNotificationManager.schedulingIssue {
                HStack {
                    Text(l10n.completionReminderIssue).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Button(l10n.recordStorageRetry) {
                        FocusCompletionNotificationCoordinator.reconcile()
                    }
                    .font(.caption.weight(.semibold))
                    .frame(minWidth: 44, minHeight: 44)
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 16)
        .task { await completionNotificationManager.refreshAuthorization() }
        .alert(l10n.completionReminderIntroTitle, isPresented: $showCompletionReminderIntro) {
            Button(l10n.completionReminderContinue) { confirmCompletionReminderPermission() }
            Button(l10n.cancel, role: .cancel) {}
        } message: {
            Text(l10n.completionReminderIntro)
        }
    }

    private func settingsTabView(profile: DeviceLayoutProfile, ownsPage: Bool) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(l10n.materialSection).font(.subheadline.weight(.semibold))
                    if #available(iOS 26.0, macOS 26.0, *) {
                        Picker("", selection: Binding(get: { glassAppearance }, set: { newValue in glassAppearanceRaw = newValue.rawValue })) {
                            ForEach(GlassAppearance.allCases) { item in Text(l10n.appearanceLabel(item)).tag(item) }
                        }.pickerStyle(.segmented).id("\(useLiquidGlass)-\(appLanguage.rawValue)")
                    } else {
                        HStack { Text(l10n.currentMaterial).font(.subheadline); Spacer(); Text(l10n.appearanceLabel(.frosted)).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary) }
                    }
                    Text(l10n.systemFollowHint).font(.caption).foregroundStyle(.secondary)
                }.padding(16).focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(l10n.mottoSection).font(.subheadline.weight(.semibold))
                        Spacer()
                        if mottoJustSaved {
                            Text(l10n.saved).font(.caption.weight(.semibold)).foregroundStyle(.green).transition(.opacity)
                        }
                    }
                    TextField(l10n.mottoPlaceholder, text: $mottoDraft).font(.subheadline).focused($mottoFocused).submitLabel(.done)
                        .onSubmit { saveMotto() }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous).fill(Color.primary.opacity(0.08)))
                        .contentShape(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous))
                        .focusFieldOutline(mottoFocused, accent: accentColor, cornerRadius: AppRadius.inner)
                        .accessibilityIdentifier("settings.motto")
                    HStack(spacing: 10) {
                        Button { mottoDraft = ""; customMotto = "" } label: {
                            Text(l10n.clear).font(.caption.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.vertical, 8)
                                .background(Capsule().fill(Color.primary.opacity(0.10)))
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        }.buttonStyle(SpringCapsuleStyle())
                        Button { saveMotto() } label: {
                            Text(l10n.save).font(.caption.weight(.semibold)).foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: effectiveColorScheme)).frame(maxWidth: .infinity).padding(.vertical, 8)
                                .background(Capsule().fill(accentColor))
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        }.buttonStyle(SpringCapsuleStyle())
                    }
                }.padding(16).focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 12) {
                    Text(l10n.moriSettingsTitle).font(.subheadline.weight(.semibold))
                    Toggle(isOn: $moriQuietMode) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(l10n.moriQuietModeTitle).font(.subheadline.weight(.medium))
                            Text(l10n.moriQuietModeHint).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Divider().opacity(0.35)
                    Toggle(isOn: $moriAutonomousEnabled) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(l10n.moriAutonomousTitle).font(.subheadline.weight(.medium))
                            Text(l10n.moriAutonomousHint).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .disabled(moriQuietMode)
                }
                .padding(16)
                .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 9) {
                    Text(l10n.moriAIConsentTitle).font(.subheadline.weight(.semibold))
                    let permitted = onlineMoriRequestPermitted(for: resolvedMoriAIEndpoint)
                    HStack(spacing: 10) {
                        Text(permitted ? l10n.moriAIConsentGranted : l10n.moriAIConsentPending)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        if permitted || !moriAutomaticConsentEndpoint.isEmpty {
                            Button(l10n.moriAIConsentRevoke, action: revokeMoriAIConsent)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(focusReadableAccent(for: .red, colorScheme: effectiveColorScheme))
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                                .buttonStyle(.plain)
                        } else {
                            Button(l10n.moriAutoPermissionAllow, action: requestMoriAutomaticConsentFromSettings)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("mori.auto.consent")
                        }
                    }
                    Text(l10n.moriAIConsentHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    privacyDataDisclosure(ownsPage: ownsPage)
                    Divider()
                    Text(l10n.moriHistoryTitle).font(.subheadline.weight(.semibold))
                    Text(l10n.moriHistoryHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if moriHistoryClearFailed {
                        Text(l10n.moriHistoryClearFailed).font(.caption).foregroundStyle(.secondary)
                    }
                    if moriHistoryClearResidue {
                        Text(l10n.moriHistoryClearResidue).font(.caption).foregroundStyle(.secondary)
                    }
                    if moriHistoryIssue || !moriHistoryReady {
                        HStack {
                            Text(moriHistoryReady ? l10n.moriHistorySaveFailed : l10n.moriHistoryUnavailable)
                                .font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            Button(l10n.moriHistoryRetry, action: loadMoriHistoryIfNeeded)
                                .font(.caption.weight(.semibold))
                                .frame(minWidth: 44, minHeight: 44)
                                .buttonStyle(.plain)
                        }
                    } else if moriConversation.isEmpty && moriDraftMessage.isEmpty {
                        Text(l10n.moriHistoryEmpty).font(.caption).foregroundStyle(.secondary)
                    }
                    Button(l10n.moriHistoryClear, role: .destructive) {
                        guard ownsPage, scenePhase == .active, selectedTab == .settings else { return }
                        showMoriHistoryClearConfirmation = true
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(focusReadableAccent(for: .red, colorScheme: effectiveColorScheme))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("mori.history.clear-local")
                }
                .padding(16)
                .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 9) {
                    Text(l10n.moriAIEndpointTitle).font(.subheadline.weight(.semibold))
                    TextField(l10n.moriAIEndpointPlaceholder, text: $moriAIEndpoint)
                        .focused($endpointFocused)
                        .font(.subheadline)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous)
                            .fill(Color.primary.opacity(0.08)))
                        .focusFieldOutline(endpointFocused, accent: accentColor, cornerRadius: AppRadius.inner)
                    Text(l10n.moriAIEndpointHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.languageSection).font(.subheadline.weight(.semibold)).padding(.horizontal, 16)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(AppLanguage.allCases) { lang in
                                let selected = appLanguage == lang
                                Button {
                                    languageRaw = lang.rawValue
                                    if scenePhase == .active { syncHomeWidget() }
                                } label: {
                                    Text(lang.nativeName).font(.caption.weight(.semibold)).foregroundStyle(.primary).lineLimit(1).fixedSize()
                                        .padding(.horizontal, 14).padding(.vertical, 8)
                                        .background(Capsule().fill(selected ? accentColor.opacity(0.22) : Color.primary.opacity(effectiveColorScheme == .dark ? 0.14 : 0.08)))
                                        .overlay(Capsule().strokeBorder(selected ? accentColor : Color.primary.opacity(0.16), lineWidth: selected ? 1.5 : 0.75))
                                        .frame(minWidth: 44, minHeight: 44)
                                        .contentShape(Rectangle())
                                }.buttonStyle(SpringCapsuleStyle())
                                .accessibilityAddTraits(selected ? .isSelected : [])
                            }
                        }.padding(.horizontal, 16)
                    }
                }.padding(.vertical, 14).focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.themeColorSection).font(.subheadline.weight(.semibold)).padding(.horizontal, 16)
                    ColorSwatchCapsuleRow(swatches: ColorSwatchOption.themes, selectedHex: $themeHex, customPickerColor: $customThemeColor, accentColor: accentColor, effectiveColorScheme: effectiveColorScheme, l10n: l10n)
                }.padding(.vertical, 14).focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                MoriAppearanceSettingsCard(selectedHex: $moriColorHex, l10n: l10n,
                    accentColor: accentColor, colorScheme: effectiveColorScheme,
                    isActive: ownsPage && scenePhase == .active && selectedTab == .settings,
                    availableWidth: profile.visibleContentWidth)

                VStack(alignment: .leading, spacing: 10) {
                    Text(l10n.bgColorSection).font(.subheadline.weight(.semibold)).padding(.horizontal, 16)
                    ColorSwatchCapsuleRow(swatches: ColorSwatchOption.backgrounds, selectedHex: $bgHex, customPickerColor: $customBgColor, accentColor: accentColor, effectiveColorScheme: effectiveColorScheme, l10n: l10n, isSuppressed: hasActiveBgImage, onSelectPreset: { clearBackgroundSelectionForColor() })
#if canImport(UIKit)
                    settingsBackgroundPhotoGrid(availableWidth: profile.visibleContentWidth)
#endif
                    if hasActiveBgImage {
                        VStack(spacing: 6) {
                            HStack { Text(l10n.bgBlur).font(.caption.weight(.semibold)).foregroundStyle(.secondary); Spacer(); Text("\(Int(bgImageBlur))").font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
                            Slider(value: $bgImageBlur, in: 0...35).tint(accentColor)
                        }.padding(.horizontal, 16).padding(.top, 2)
                    }
                }.padding(.vertical, 14).focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(spacing: 12) {
                    completionReminderRow
                    Divider().padding(.horizontal, 16)
                    Toggle(isOn: $soundEnabled) { Text(l10n.completionSound).font(.subheadline.weight(.medium)) }.padding(.horizontal, 16)
                        .onChange(of: soundEnabled) { _, enabled in
                            if enabled { UISounds.playCompletion(id: selectedSoundID) }
                            FocusCompletionNotificationCoordinator.reconcile()
                        }
                    if soundEnabled {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(CompletionSoundOption.all) { opt in
                                    let selected = selectedSoundID == opt.id
                                    Button { selectedSoundID = opt.id; UISounds.playCompletion(id: opt.id) } label: {
                                        Text(l10n.soundName(opt.key)).font(.caption.weight(.semibold)).foregroundStyle(.primary).fixedSize()
                                            .padding(.horizontal, 12).padding(.vertical, 7)
                                            .background(Capsule().fill(selected ? accentColor.opacity(0.22) : Color.primary.opacity(effectiveColorScheme == .dark ? 0.14 : 0.08)))
                                            .overlay(Capsule().strokeBorder(selected ? accentColor : Color.primary.opacity(0.16), lineWidth: selected ? 1.5 : 0.75))
                                            .frame(minWidth: 44, minHeight: 44)
                                            .contentShape(Rectangle())
                                    }.buttonStyle(SpringCapsuleStyle())
                                    .accessibilityAddTraits(selected ? .isSelected : [])
                                }
                            }.padding(.horizontal, 16)
                        }
                    }
                }.padding(.vertical, 14).focusContentSurface(colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)
                .compatHapticSelection(selectedSoundID)

                settingsBuildInfo
            }
            .padding(.top, 8)
            .padding(.horizontal, profile.horizontalMargin)
            .padding(.bottom, 12)
            .frame(maxWidth: profile.contentMaxWidth).frame(maxWidth: .infinity)
        }
        .focusMainScrollMargins()
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder
    private var settingsBuildInfo: some View {
        // Display only actual Info.plist identity, never a hard-coded
        // release claim. It is useful when the owner reports a device bug.
        if let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
           let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String,
           !version.isEmpty, !build.isEmpty {
            Text(l10n.appBuildVersion(version, build))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("settings.build.version")
        }
    }

    @ViewBuilder
    private func bottomDock(profile: DeviceLayoutProfile, nativeFrost: Bool) -> some View {
        if FocusDockPlacementPolicy.usesCompactMenu(available: profile.viewportWidth) {
            // Exceptional narrow windows cannot fit four separate 44pt
            // destinations. Native menu keeps every destination available.
            Menu {
                ForEach(DockTab.primaryTabs) { tab in
                    Button { selectTab(tab) } label: {
                        Label(l10n.tabTitle(tab), systemImage: selectedTab.primaryDockTab == tab ? "checkmark" : tab.icon)
                    }
                }
            } label: {
                Image(systemName: selectedTab.primaryDockTab.selectedIcon)
                    .font(.system(size: 20, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .circularIconSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, interactive: true)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(l10n.tabTitle(selectedTab.primaryDockTab))
            .frame(maxWidth: .infinity)
        } else if useLiquidGlass {
#if canImport(UIKit)
            NativeLiquidTabBar(selectedTab: Binding(get: { selectedTab.primaryDockTab }, set: { selectTab($0) }), tabs: DockTab.primaryTabs, accentColor: UIColor(accentColor), titles: DockTab.primaryTabs.map { l10n.tabTitle($0) }, forceCompactTraits: horizontalSizeClass != .regular)
                .frame(maxWidth: .infinity).frame(height: 58)
                .safeAreaPadding(.bottom, 0)
                .ignoresSafeArea(.container, edges: .bottom)
#else
            FrostedEdgeDock(selectedTab: Binding(get: { selectedTab.primaryDockTab }, set: { selectTab($0) }), accentColor: accentColor, colorScheme: effectiveColorScheme, l10n: l10n, maxWidth: profile.dockMaxWidth, nativeFrost: nativeFrost)
#endif
        } else {
            FrostedEdgeDock(selectedTab: Binding(get: { selectedTab.primaryDockTab }, set: { selectTab($0) }), accentColor: accentColor, colorScheme: effectiveColorScheme, l10n: l10n, maxWidth: profile.dockMaxWidth, nativeFrost: nativeFrost)
        }
    }

    private func handleBgDeleteTap(_ item: SavedBgImageItem) {
        if confirmDeleteBgID == item.id {
            confirmDeleteBgTask?.cancel(); hapticMediumTrigger += 1
            confirmDeleteBgID = nil; deleteBgImage(item)
        } else {
            hapticWarningTrigger += 1
            withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) { confirmDeleteBgID = item.id }
            let targetID = item.id
            confirmDeleteBgTask?.cancel()
            confirmDeleteBgTask = Task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    if confirmDeleteBgID == targetID {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.80)) { confirmDeleteBgID = nil }
                    }
                }
            }
        }
    }

    private func saveMotto() {
        customMotto = mottoDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        mottoDraft = customMotto; mottoFocused = false; hapticSuccessTrigger += 1
        withAnimation(.easeInOut(duration: 0.2)) { mottoJustSaved = true }
        mottoResetTask?.cancel()
        mottoResetTask = Task {
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run { withAnimation(.easeInOut(duration: 0.25)) { mottoJustSaved = false } }
        }
    }

    private func deleteBgImage(_ item: SavedBgImageItem) {
#if canImport(UIKit)
        guard bgGalleryReady, BackgroundGalleryStore.delete(item.filename) else {
            // A failed removal must keep the thumbnail/index and let the
            // user make a real second attempt rather than abandon a file.
            reportBgPhotoIssue(l10n.bgPhotoDeleteFailed)
            return
        }
        // Physical deletion/known absence is authoritative even if writing
        // the index fails. A retryable entry must never let a late decode
        // resurrect the deleted private image in the current process.
        let wasSelecting = bgPhotoLoadGate.selection?.id == item.id
        bgPhotoLoadGate.markFileRemoved(id: item.id)
        if wasSelecting {
            bgSelectionTask?.cancel()
            bgSelectionTask = nil
        }
        bgThumbnailCache.removeValue(forKey: item.id)
        if activeBackgroundPhoto?.id == item.id { activeBackgroundPhoto = nil }

        let proposed = savedBgImages.filter { $0.id != item.id }
        guard commitBgGallery(proposed) else {
            reportBgPhotoIssue(l10n.bgPhotoDeleteFailed)
            return
        }
        if activeBgImageID == item.id { activeBgImageID = ""; bgImageBlur = 0 }
#endif
    }

    @discardableResult
    private func commitBgGallery(_ proposed: [SavedBgImageItem]) -> Bool {
        guard bgGalleryReady, let data = try? JSONEncoder().encode(proposed),
              let json = String(data: data, encoding: .utf8) else { return false }
        savedBgImagesJSON = json
        guard UserDefaults.standard.string(forKey: "zilvzhong.v7.savedBgImagesJSON") == json else { return false }
        savedBgImages = proposed
        return true
    }

    private func handleWidgetCommand() {
        guard didLoadData, scenePhase == .active else { return }
        if let blocked = blockedLocalCompletion {
            guard Date() >= nextRecordRetryAt else { return }
            finishSession(completedNaturally: blocked.completedNaturally)
            if blockedLocalCompletion != nil { return }
        }
        loadRecordHistoryIfNeeded()
        loadTaskBoardIfNeeded()
        // A legacy exact end can coexist with pending journals for different
        // older IDs. Protect it before any bulk drain/command acknowledgement.
        guard settleExactLegacyFinish() else { return }
        if let event = pendingIdlePublication {
            // A widget may have already started a distinct session while
            // the previous idle write was unavailable. Its new identity wins.
            guard let observed = FocusWidgetSharedStore.readForMutation() else {
                reportRecordStorageIssue()
                return
            }
            let latest = observed.snapshot
            if latest.supersedesCompletion(event) {
                pendingIdlePublication = nil
                restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
                reconcileLiveActivityAfterRestore()
            } else if syncHomeWidget(ending: event) {
                pendingIdlePublication = nil
                if !event.requiresHistoryRecord || records.contains(where: { $0.id == event.id }) {
                    FocusWidgetSharedStore.acknowledgePendingCompletions([event.id])
                }
                publishFinishedActivity(event)
            } else { return }
        }

        // Completion events are durable and ordered separately from the latest
        // timer snapshot. A new widget Start may replace that snapshot before
        // the app is foregrounded; the completion queue must still be drained.
        let observedHint = FocusWidgetSharedStore.peekCommand()
        let pendingCompletions = FocusWidgetSharedStore.loadPendingCompletions()
        if !pendingCompletions.isEmpty {
            var committedIDs = Set<UUID>()
            for completion in pendingCompletions {
                if recordWidgetCompletion(completion) { committedIDs.insert(completion.id) }
            }
            // A separately published exact hint must not be consumed just
            // because other IDs happened to be journaled. Leave all events
            // retryable if it appeared after the first read.
            guard !hasUnsettledLegacyFinish else { return }
            if let observedHint { _ = FocusWidgetSharedStore.consumeCommand(observedHint) }
            // Restore while the matching event still exists. A process may
            // have finished the widget intent's journal write but not its
            // idle snapshot write. Loading can now resolve that exact ID.
            restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
            let recoveredIdle = !isRunning && !isPaused
            if recoveredIdle {
                isBreakMode = false
                remainingSeconds = totalSessionSeconds
                elapsedSeconds = 0
                accumulatedElapsedSeconds = 0
            }
            syncTimerWithClock()
            // Commit the recovered/latest state before acknowledging only
            // these events. A different newly started ID keeps its own clock.
            guard syncHomeWidget() else {
                reportRecordStorageIssue()
                return
            }
            FocusWidgetSharedStore.acknowledgePendingCompletions(committedIDs)
            if isRunning || isPaused {
                reconcileLiveActivityAfterRestore()
            } else if recoveredIdle {
                FocusLiveActivityCoordinator.clearOrphansIfIdle()
            }
            return
        }

        guard let command = FocusWidgetSharedStore.peekCommand() else {
            reconcileStoredTimerIfNeeded()
            return
        }
        switch command.action {
        case "sync":
            _ = FocusWidgetSharedStore.consumeCommand(command)
            restoreTimerFromWidgetSnapshotIfNeeded(force: true)
            syncTimerWithClock()
            reconcileLiveActivityAfterRestore()
        case "finish", "finishCompleted":
            // The normal path settled any exact legacy end before draining.
            // If a different exact hint appeared in the meantime, handle
            // that same event now instead of treating its future idle as history.
            if hasUnsettledLegacyFinish {
                _ = settleExactLegacyFinish()
                return
            }
            _ = FocusWidgetSharedStore.consumeCommand(command)
            guard let observed = FocusWidgetSharedStore.readForMutation() else {
                reportRecordStorageIssue()
                return
            }
            let latest = observed.snapshot
            if latest.isRunning || latest.isPaused {
                restoreTimerFromWidgetSnapshotIfNeeded(force: true)
                syncTimerWithClock()
            } else {
                restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
            }
            reconcileLiveActivityAfterRestore()
        default:
            _ = FocusWidgetSharedStore.consumeCommand(command)
        }
    }

    /// Handle an independent older command while its exact ended snapshot
    /// still exists. Even a no-history event requires its terminal journal
    /// before any idle plan replacement. Other IDs remain queued.
    private func settleExactLegacyFinish() -> Bool {
        guard let command = FocusWidgetSharedStore.peekCommand() else { return true }
        guard let observed = FocusWidgetSharedStore.readForMutation() else {
            reportRecordStorageIssue()
            return false
        }
        let latest = observed.snapshot
        guard let exact = latest.legacyPendingCompletion(command: command.action, identityIfMissing: UUID()) else {
            return true
        }
        if latest.sessionID == nil && !FocusWidgetSharedStore.commit(exact.snapshot, basedOn: observed) {
            reportRecordStorageIssue()
            return false
        }
        let journal = FocusWidgetSharedStore.enqueuePendingCompletion(exact)
        let authoritative = journal ?? exact
        let saved = authoritative.requiresHistoryRecord && recordWidgetCompletion(authoritative)
        let outcome = FocusCompletionWriteOutcome.resolve(historyRequired: authoritative.requiresHistoryRecord,
            historyCommitted: saved, journalCommitted: journal != nil)
        guard outcome != .blocked else {
            reportRecordStorageIssue()
            return false
        }
        FocusCompletionNotificationCoordinator.finish(sessionID: authoritative.id)
        let restaged = authoritative.snapshot.idleAfterOneTimeFocus()
        guard let idleBase = FocusWidgetSharedStore.readForMutation(),
              idleBase.knownIdle, idleBase.snapshot.sessionID == authoritative.id,
              FocusWidgetSharedStore.commit(restaged, basedOn: idleBase) else {
            // No late natural-completion animation for an earlier legacy
            // end, but a durable journal may safely remove its stale clock.
            if let journal {
                FocusLiveActivityCoordinator.finishJournaled(journal, showCompleted: false)
            }
            reportRecordStorageIssue()
            return false
        }
        _ = FocusWidgetSharedStore.consumeCommand(command)
        if pendingIdlePublication == nil ||
            pendingIdlePublication.map({ restaged.supersedesCompletion($0) }) == true {
            restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
            reconcileLiveActivityAfterRestore()
        }
        if journal != nil && (saved || !authoritative.requiresHistoryRecord) {
            FocusWidgetSharedStore.acknowledgePendingCompletions([authoritative.id])
        }
        WidgetCenter.shared.reloadAllTimelines()
        return true
    }

    private func recordWidgetCompletion(_ completion: FocusWidgetPendingCompletion) -> Bool {
        guard completion.isExactEndedEvent else { return false }
        let snapshot = completion.snapshot
        // Breaks and <10s/zero-length rounds own a terminal timer ID but
        // no history row, today contribution, or learned completion event.
        // Replaying them remains side-effect-free, even after a process exit.
        guard completion.requiresHistoryRecord else { return true }
        loadRecordHistoryIfNeeded()
        guard focusRecordsReady else { return false }
        // Records are only replaced after a successful atomic file commit
        // or read. An existing logical ID is already authoritative.
        if records.contains(where: { $0.id == completion.id }) {
            pendingLocalRecordDetails.removeValue(forKey: completion.id)
            return true
        }
        let captured = pendingLocalRecordDetails[completion.id]
        let matchingLocal = captured?.completedAt == snapshot.sessionCompletedAt &&
            captured?.durationSeconds == completion.recordedSeconds && captured?.title == snapshot.title
        let record = SessionRecord(
            id: completion.id, title: snapshot.title,
            mode: ClockMode(rawValue: snapshot.modeRaw) ?? .countdown,
            durationSeconds: completion.recordedSeconds, colorHex: snapshot.colorHex,
            completedAt: snapshot.sessionCompletedAt ?? snapshot.updatedAt,
            plannedSeconds: snapshot.totalSeconds, wasInterrupted: !completion.completedNaturally,
            stateRaw: matchingLocal ? captured?.stateRaw : nil,
            taskID: snapshot.taskID, taskTitleSnapshot: snapshot.taskID == nil ? nil : snapshot.title
        )
        // Commit the proposed list before exposing it or acknowledging an
        // event. A failed write must not turn into a duplicate in-memory row.
        guard saveRecords(records + [record]) else { return false }
        pendingLocalRecordDetails.removeValue(forKey: completion.id)
        // History now owns this ID. Do not repeatedly apply behavioral
        // rewards when an app process is interrupted during acknowledgement.
        applyMoriEvent(completion.completedNaturally
            ? .focusCompleted(minutes: Double(record.durationSeconds) / 60)
            : .focusInterrupted(minutes: Double(record.durationSeconds) / 60))
        return true
    }

    private func restoreTimerFromWidgetSnapshotIfNeeded(force: Bool = false, allowInactive: Bool = false) {
        guard force || (!isRunning && !isPaused) else { return }
        guard let observed = FocusWidgetSharedStore.readForMutation() else {
            reportRecordStorageIssue()
            return
        }
        var snapshot = observed.snapshot
        var recoveredRecordedFinish = false
        if let session = snapshot.sessionID,
           let committed = records.first(where: { $0.id == session }),
           let recovered = snapshot.recoveringRecordedFinish(recordID: committed.id,
                    completedAt: committed.completedAt, todaySeconds: todayTotalSeconds, at: Date()) {
            // Restore the exact committed identity, not an elapsed estimate.
            FocusCompletionNotificationCoordinator.finish(sessionID: committed.id)
            guard FocusWidgetSharedStore.commit(recovered, basedOn: observed) else {
                reportRecordStorageIssue()
                return
            }
            snapshot = recovered
            recoveredRecordedFinish = true
            FocusLiveActivityCoordinator.clearOrphansIfIdle()
        }
        let active = snapshot.isRunning || snapshot.isPaused
        // Restore a deliberate task selection across a cold launch. Never
        // attach an idle timer to a task that was completed or removed.
        let nextID = snapshot.nextPlan == nil ? snapshot.taskID : snapshot.nextPlan?.taskID
        let restoredTask = tasks.first { $0.id == nextID && !$0.isCompleted }
        guard active || allowInactive || recoveredRecordedFinish || restoredTask != nil ||
              (snapshot.restoreAfterFocusSeconds != nil && snapshot.sessionCompletedAt == nil) else { return }
        if (snapshot.isRunning || snapshot.isPaused), snapshot.sessionID == nil {
            // Legacy timer: persist its logical identity before publishing
            // an Activity. The Activity must never have an invented ID.
            snapshot.sessionID = UUID()
            guard FocusWidgetSharedStore.commit(snapshot, basedOn: observed) else {
                reportRecordStorageIssue()
                return
            }
        }
        selectedTaskID = taskBoardReady ? restoredTask?.id : nextID
        pendingEndSessionID = nil
        if active || snapshot.sessionCompletedAt != nil { hasStartedSessionBefore = true }
        activeSessionIdentity = snapshot.sessionID
        mode = ClockMode(rawValue: snapshot.modeRaw) ?? .countdown
        totalSessionSeconds = max(1, snapshot.totalSeconds)
        if !active {
            if let restoredTask, snapshot.restoreAfterFocusSeconds == nil {
                applyTaskPlan(restoredTask)
            } else {
                let minutes = min(720, max(1, totalSessionSeconds / 60))
                if let original = snapshot.restoreAfterFocusSeconds {
                    focusMinutes = min(720, max(1, original / 60))
                } else if snapshot.modeRaw == "countdown" || snapshot.totalSeconds >= 60 {
                    focusMinutes = minutes
                }
                wheelHours = minutes / 60
                wheelMinutes = minutes % 60
            }
        }
        activeSessionTaskTitle = (snapshot.isRunning || snapshot.isPaused) ? snapshot.title : ""
        activeSessionColorHex = snapshot.colorHex
        activeSessionTaskID = (snapshot.isRunning || snapshot.isPaused) ? snapshot.taskID : nil
        isBreakMode = !(snapshot.isFocusSession ?? true)
        isPaused = snapshot.isPaused
        isRunning = snapshot.isRunning
        let now = Date()
        if mode == .countdown {
            targetEndDate = snapshot.isRunning ? snapshot.endDate : nil
            remainingSeconds = active ? snapshot.remainingSeconds(at: now) : totalSessionSeconds
            sessionStartDate = nil
        } else {
            sessionStartDate = snapshot.isRunning ? snapshot.startDate : nil
            elapsedSeconds = active ? snapshot.elapsedSeconds(at: now) : 0
            accumulatedElapsedSeconds = elapsedSeconds
            targetEndDate = nil
        }
        if !active && nextID != nil && restoredTask == nil && taskBoardReady {
            restoreOrdinaryFocusPlan()
        } else if !active && selectedTaskID == nil && !isBreakMode {
            rememberOrdinaryFocusPlan()
        }
    }

    private func reconcileLiveActivityAfterRestore() {
        guard scenePhase == .active else { return }
        FocusCompletionNotificationCoordinator.reconcile()
        if (isRunning || isPaused), let id = activeSessionIdentity {
            // The coordinator reads the committed snapshot again when its
            // previous ActivityKit operation has actually finished.
            FocusLiveActivityCoordinator.refresh(sessionID: id, startIfMissing: true)
        } else if !isRunning && !isPaused {
            FocusLiveActivityCoordinator.clearOrphansIfIdle()
        }
    }

    private func currentNextFocusPlan() -> FocusNextPlan {
        let selection = selectedTask
        if !taskBoardReady, let stored = FocusWidgetSharedStore.readForMutation()?.snapshot,
           stored.sessionID == activeSessionIdentity, let preserved = stored.nextPlan {
            return preserved
        }
        // Removing/completing a task during its active round does not change
        // historical attribution, but the next starts in the ordinary plan.
        if selection == nil && (isRunning || isPaused) && activeSessionTaskID != nil {
            let minutes = min(720, max(1, ordinaryFocusMinutes > 0 ? ordinaryFocusMinutes : 25))
            return FocusNextPlan(taskID: nil, title: l10n.focus, colorHex: themeHex,
                modeRaw: (ClockMode(rawValue: ordinaryFocusModeRaw) ?? .countdown).rawValue,
                totalSeconds: minutes * 60)
        }
        return FocusNextPlan(taskID: selection?.id, title: selection?.title ?? l10n.focus,
                             colorHex: selection?.colorHex ?? themeHex,
                             modeRaw: (selection?.mode ?? mode).rawValue,
                             totalSeconds: min(720, max(1, selection?.estimatedMinutes ?? focusMinutes)) * 60)
    }

    private func makeWidgetSnapshot(at now: Date) -> FocusWidgetSnapshot {
        let next = currentNextFocusPlan()
        return FocusWidgetSnapshot(
            modeRaw: mode.rawValue,
            title: currentSessionTitle,
            colorHex: activeColorHexString,
            isRunning: isRunning,
            isPaused: isPaused,
            totalSeconds: max(1, totalSessionSeconds),
            endDate: targetEndDate,
            startDate: sessionStartDate,
            frozenSeconds: mode == .countdown ? remainingSeconds : elapsedSeconds,
            updatedAt: now,
            todayFocusSeconds: sharedTodayBaseline(at: now),
            isFocusSession: !isBreakMode,
            taskID: (isRunning || isPaused) ? activeSessionTaskID : selectedTask?.id,
            languageRaw: appLanguage.rawValue,
            sessionID: (isRunning || isPaused) ? activeSessionIdentity : nil,
            restoreAfterFocusSeconds: mode == .countdown && !isBreakMode && totalSessionSeconds != focusMinutes * 60
                ? max(60, focusMinutes * 60) : nil,
            nextPlan: (isRunning || isPaused) ? next : nil
        )
    }

    private func sharedTodayBaseline(at now: Date) -> Int {
        let known = records.filter { Calendar.current.isDate($0.completedAt, inSameDayAs: now) }
            .reduce(0) { FocusInsightsPolicy.addSeconds($0, $1.durationSeconds) }
        let ids = Set(records.map(\.id))
        let pending = FocusWidgetSharedStore.loadPendingCompletions().filter {
            $0.requiresHistoryRecord && !ids.contains($0.id) &&
            Calendar.current.isDate($0.snapshot.sessionCompletedAt ?? $0.snapshot.updatedAt, inSameDayAs: now)
        }.reduce(0) { $0 + $1.recordedSeconds }
        if focusRecordsReady { return FocusInsightsPolicy.addSeconds(known, pending) }
        // If the authoritative history is temporarily locked, don't publish
        // an artificial zero or double count existing pending events.
        let prior = FocusWidgetSharedStore.load()
        let cached = Calendar.current.isDate(prior.updatedAt, inSameDayAs: now)
            ? max(0, prior.todayFocusSeconds ?? 0) : 0
        return max(cached, FocusInsightsPolicy.addSeconds(known, pending))
    }

    private var hasUnsettledLegacyFinish: Bool {
        guard let hint = FocusWidgetSharedStore.peekCommand() else { return false }
        return FocusWidgetSharedStore.load().legacyPendingCompletion(command: hint.action,
                                                                      identityIfMissing: UUID()) != nil
    }

    /// Read-only reconciliation when a persisted start/pause/end succeeded
    /// but its advisory command was lost before the foreground saw it.
    private func reconcileStoredTimerIfNeeded() {
        guard blockedLocalCompletion == nil, pendingIdlePublication == nil else { return }
        guard let observed = FocusWidgetSharedStore.readForMutation() else {
            reportRecordStorageIssue()
            return
        }
        guard observed.wasStored else { return }
        let stored = observed.snapshot
        if stored.isRunning || stored.isPaused {
            let historyOwnsEnd = stored.sessionID.map { id in records.contains(where: { $0.id == id }) } == true
            guard historyOwnsEnd || !stored.matchesActiveClock(id: activeSessionIdentity, running: isRunning, paused: isPaused,
                     mode: mode.rawValue, total: totalSessionSeconds, end: targetEndDate,
                     start: sessionStartDate, frozen: mode == .countdown ? remainingSeconds : elapsedSeconds) else { return }
            restoreTimerFromWidgetSnapshotIfNeeded(force: true)
            reconcileLiveActivityAfterRestore()
        } else if (isRunning || isPaused), stored.sessionCompletedAt != nil {
            restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
            reconcileLiveActivityAfterRestore()
        }
    }

    @discardableResult
    private func syncHomeWidget(ending: FocusWidgetPendingCompletion? = nil) -> Bool {
        guard blockedLocalCompletion == nil, !hasUnsettledLegacyFinish else { return false }
        if let pending = pendingIdlePublication, pending.id != ending?.id { return false }
        guard let observed = FocusWidgetSharedStore.readForMutation() else {
            reportRecordStorageIssue()
            return false
        }
        let stored = observed.snapshot
        var proposed = makeWidgetSnapshot(at: Date())
        if !taskBoardReady && (stored.taskID != nil || stored.nextPlan?.taskID != nil) {
            if let ending {
                // Preserve the exact captured next plan while the board is
                // unreadable; a failed read is not evidence of deletion.
                var preserved = ending.snapshot.idleAfterOneTimeFocus()
                preserved.todayFocusSeconds = proposed.todayFocusSeconds
                preserved.updatedAt = proposed.updatedAt
                preserved.languageRaw = proposed.languageRaw
                proposed = preserved
            } else if proposed.isRunning || proposed.isPaused {
                proposed.nextPlan = stored.nextPlan
            } else {
                var preserved = stored
                preserved.todayFocusSeconds = proposed.todayFocusSeconds
                preserved.languageRaw = proposed.languageRaw
                // Do not change the exact active timer/terminal identity.
                if !stored.isRunning && !stored.isPaused { proposed = preserved }
            }
        }
        if proposed.isRunning || proposed.isPaused {
            // Ordinary task/theme/history changes can refresh metadata, but
            // not replace a different or differently paused real clock.
            guard stored.matchesActiveClock(id: proposed.sessionID, running: proposed.isRunning,
                      paused: proposed.isPaused, mode: proposed.modeRaw, total: proposed.totalSeconds,
                      end: proposed.endDate, start: proposed.startDate, frozen: proposed.frozenSeconds) else {
                reconcileStoredTimerIfNeeded()
                return false
            }
        } else if stored.isRunning || stored.isPaused {
            // The foreground may intentionally replace a committed exact
            // end, but ordinary idle UI cannot overwrite a live widget.
            guard let ending, stored.sessionID == ending.id else {
                reconcileStoredTimerIfNeeded()
                return false
            }
        }
        if let ending {
            guard !stored.supersedesCompletion(ending) else {
                reconcileStoredTimerIfNeeded()
                return false
            }
            proposed.sessionID = ending.id
            proposed.sessionCompletedAt = ending.snapshot.sessionCompletedAt
            proposed.restagedAfterCompletion = true
        } else if !proposed.isRunning && !proposed.isPaused, stored.restagedAfterCompletion == true {
            // Keep the terminal identity until the next actual Start.
            proposed.sessionID = stored.sessionID
            proposed.sessionCompletedAt = stored.sessionCompletedAt
            proposed.restagedAfterCompletion = true
        }
        guard FocusWidgetSharedStore.commit(proposed, basedOn: observed) else {
            reportRecordStorageIssue()
            return false
        }
        acknowledgeOrdinaryWheelPublication(proposed)
        WidgetCenter.shared.reloadAllTimelines()
        FocusCompletionNotificationCoordinator.reconcile()
        return true
    }

    private func switchMode(to newMode: ClockMode) {
        handleWidgetCommand()
        guard !isRunning && !isPaused && newMode != mode, commitPendingTimerTaskDuration() else { return }
        guard taskBoardReady || selectedTaskID == nil else { reportRecordStorageIssue(); return }
        if let selectedTaskID,
           let taskIndex = tasks.firstIndex(where: { $0.id == selectedTaskID }) {
            var proposed = tasks
            proposed[taskIndex].mode = newMode
            guard commitTasks(proposed) else { return }
        }
        // An explicitly different mode supersedes the unlinked wheel
        // publish ticket. Keep the user's ordinary duration preference.
        cancelOrdinaryWheelPublication()
        withAnimation(accessibilityReduceMotion ? nil : .compatSnappy(duration: 0.28)) {
            mode = newMode; showDurationWheel = false; isDraggingWheel = false
            pendingEndSessionID = nil
            targetEndDate = nil; sessionStartDate = nil; accumulatedElapsedSeconds = 0
            isBreakMode = false
            if newMode == .countdown {
                let safeMins = max(1, focusMinutes)
                remainingSeconds = safeMins * 60; totalSessionSeconds = safeMins * 60
            } else { elapsedSeconds = 0 }
        }
        rememberOrdinaryFocusPlan()
        syncHomeWidget()
    }

    private func resetToFocusMinutes() {
        let mins = max(1, focusMinutes)
        totalSessionSeconds = mins * 60
        remainingSeconds = mins * 60
        elapsedSeconds = 0
    }

    private func startSession() {
        handleWidgetCommand()
        guard !isRunning, !isPaused, pendingIdlePublication == nil, !hasUnsettledLegacyFinish else { return }
        guard taskBoardReady || selectedTaskID == nil else { reportRecordStorageIssue(); return }
        if let pendingTimerTaskID, pendingTimerTaskID == selectedTaskID,
           !commitPendingTimerTaskDuration() { return }
        guard let observed = FocusWidgetSharedStore.readForMutation() else {
            reportRecordStorageIssue()
            return
        }
        // A widget can start successfully even if its sync hint is lost.
        // Reflect its current owner instead of creating a second timer.
        if observed.snapshot.isRunning || observed.snapshot.isPaused {
            restoreTimerFromWidgetSnapshotIfNeeded(force: true)
            reconcileLiveActivityAfterRestore()
            return
        }
        let now = Date()
        let taskForSession = isBreakMode ? nil : selectedTask
        var proposed = makeWidgetSnapshot(at: now)
        proposed.taskID = taskForSession?.id
        proposed.title = taskForSession?.title ?? (isBreakMode ? l10n.rest : l10n.focus)
        proposed.colorHex = taskForSession?.colorHex ?? themeHex
        proposed.nextPlan = currentNextFocusPlan()
        if mode == .countdown {
            let mins = min(720, max(1, totalSessionSeconds >= 60 ? totalSessionSeconds / 60 : focusMinutes))
            proposed.totalSeconds = mins * 60
            proposed.restoreAfterFocusSeconds = !isBreakMode && proposed.totalSeconds != focusMinutes * 60
                ? max(60, focusMinutes * 60) : nil
        }
        proposed.start(at: now)
        proposed.isFocusSession = !isBreakMode
        // Actual state becomes visible only from a verified stored snapshot.
        // The user's animation, haptic and Mori behavior stay the same on success.
        guard FocusWidgetSharedStore.commit(proposed, basedOn: observed) else {
            reportRecordStorageIssue()
            reconcileStoredTimerIfNeeded()
            return
        }
        // Start committed the newest actual local choice atomically, so
        // no delayed idle wheel publication may follow this active owner.
        cancelOrdinaryWheelPublication()
        activeSessionIdentity = proposed.sessionID
        hasStartedSessionBefore = true
        pendingEndSessionID = nil
        showDurationWheel = false; isDraggingWheel = false
        activeSessionTaskID = proposed.taskID
        activeSessionTaskTitle = proposed.title
        activeSessionColorHex = proposed.colorHex
        if !isBreakMode { applyMoriEvent(.focusStarted) }
        if mode == .countdown {
            totalSessionSeconds = proposed.totalSeconds
            remainingSeconds = proposed.frozenSeconds
            let mins = proposed.totalSeconds / 60
            wheelHours = mins / 60; wheelMinutes = mins % 60
            targetEndDate = proposed.endDate
            sessionStartDate = nil; accumulatedElapsedSeconds = 0
        } else {
            elapsedSeconds = 0; accumulatedElapsedSeconds = 0
            sessionStartDate = proposed.startDate; targetEndDate = nil
        }
        if focusRecordsReady { recordWarningPresented = false }
        hapticMediumTrigger += 1
        withAnimation(.spring(response: 0.44, dampingFraction: 0.76)) { isRunning = true; isPaused = false }
        WidgetCenter.shared.reloadAllTimelines()
        reconcileLiveActivityAfterRestore()
    }

    private func togglePauseResume() {
        if let blocked = blockedLocalCompletion {
            finishSession(completedNaturally: blocked.completedNaturally)
            return
        }
        let owner = activeSessionIdentity
        let expectedPaused = isPaused
        let expectedRunning = isRunning
        handleWidgetCommand()
        // If the rendered action became stale while a widget changed state,
        // reconcile rather than toggling the opposite phase a second time.
        guard owner == activeSessionIdentity, isRunning == expectedRunning, isPaused == expectedPaused,
              isRunning || isPaused else { return }
        guard let observed = FocusWidgetSharedStore.readForMutation(), observed.wasStored else {
            reportRecordStorageIssue()
            return
        }
        guard observed.snapshot.matchesActiveOwner(owner, paused: expectedPaused) else {
            reconcileStoredTimerIfNeeded()
            if !observed.snapshot.isRunning && !observed.snapshot.isPaused && observed.snapshot.sessionCompletedAt == nil {
                reportRecordStorageIssue()
            }
            return
        }
        let now = Date()
        if observed.snapshot.hasExpiredCountdown(at: now) {
            restoreTimerFromWidgetSnapshotIfNeeded(force: true)
            finishSession(completedNaturally: true)
            return
        }
        var proposed = observed.snapshot
        proposed.nextPlan = currentNextFocusPlan()
        proposed.todayFocusSeconds = sharedTodayBaseline(at: now)
        proposed.updatedAt = now
        guard proposed.toggle(at: now),
              FocusWidgetSharedStore.commit(proposed, basedOn: observed) else {
            reportRecordStorageIssue()
            reconcileStoredTimerIfNeeded()
            return
        }
        pendingEndSessionID = nil
        if focusRecordsReady { recordWarningPresented = false }
        activeSessionTaskID = proposed.taskID
        activeSessionTaskTitle = proposed.title
        activeSessionColorHex = proposed.colorHex
        totalSessionSeconds = max(1, proposed.totalSeconds)
        hapticMediumTrigger += 1
        applyMoriEvent(expectedPaused ? .focusResumed : .focusPaused)
        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
            targetEndDate = proposed.endDate
            sessionStartDate = proposed.startDate
            if proposed.modeRaw == "countdown" {
                remainingSeconds = proposed.remainingSeconds(at: now)
                accumulatedElapsedSeconds = 0
            } else {
                elapsedSeconds = proposed.elapsedSeconds(at: now)
                accumulatedElapsedSeconds = elapsedSeconds
            }
            isPaused = proposed.isPaused; isRunning = proposed.isRunning
        }
        WidgetCenter.shared.reloadAllTimelines()
        reconcileLiveActivityAfterRestore()
    }

    private func finishSession(completedNaturally: Bool) {
        guard isRunning || isPaused || blockedLocalCompletion != nil else { return }
        pendingEndSessionID = nil
        let proposed: FocusWidgetPendingCompletion
        if let blocked = blockedLocalCompletion {
            proposed = blocked
        } else {
            let now = Date()
            var ended = makeWidgetSnapshot(at: now)
            // Resolve at the actual absolute clock, including a deadline
            // crossed between a user's manual confirmation and this call.
            let recordID = activeSessionIdentity ?? UUID()
            activeSessionIdentity = recordID
            ended.sessionID = recordID
            let natural = ended.finish(at: now)
            proposed = FocusWidgetPendingCompletion(snapshot: ended, completedNaturally: natural)
            if proposed.requiresHistoryRecord {
                // Preserve the user's explicit self-assessment only.
                // Do not add a HealthKit inference to ordinary backup-
                // eligible focus history. Existing historical fields are
                // not reclassified or modified here.
                let stateRaw = manualReadiness?.rawValue
                pendingLocalRecordDetails[recordID] = SessionRecord(
                    id: recordID, title: ended.title, mode: ClockMode(rawValue: ended.modeRaw) ?? .countdown,
                    durationSeconds: proposed.recordedSeconds, colorHex: ended.colorHex,
                    completedAt: ended.sessionCompletedAt ?? now, plannedSeconds: ended.totalSeconds,
                    wasInterrupted: !natural, stateRaw: stateRaw, taskID: ended.taskID,
                    taskTitleSnapshot: ended.taskID == nil ? nil : ended.title
                )
            }
        }

        // Retain the exact end even if direct history storage is unavailable.
        // The journal contains the same non-health timer fields already used
        // by widgets, never the app-only readiness captured above.
        // Journal *every* actual terminal ID, including short/zero rounds
        // and breaks. Having no history row is not a durable completion.
        let journal = FocusWidgetSharedStore.enqueuePendingCompletion(proposed)
        let event = journal ?? proposed
        let saved = event.requiresHistoryRecord && recordWidgetCompletion(event)
        let outcome = FocusCompletionWriteOutcome.resolve(historyRequired: event.requiresHistoryRecord,
            historyCommitted: saved, journalCommitted: journal != nil)
        guard outcome != .blocked else {
            // Neither sink accepted the record. Freeze the original event
            // in memory and keep the logical identity. Do not publish a
            // false idle plan or let a later resume change the end time.
            blockedLocalCompletion = event
            isRunning = false; isPaused = true
            targetEndDate = nil; sessionStartDate = nil
            if event.snapshot.modeRaw == "countdown" { remainingSeconds = event.snapshot.frozenSeconds }
            else {
                elapsedSeconds = event.snapshot.frozenSeconds
                accumulatedElapsedSeconds = elapsedSeconds
            }
            nextRecordRetryAt = Date().addingTimeInterval(4)
            reportRecordStorageIssue()
            return
        }
        blockedLocalCompletion = nil
        FocusCompletionNotificationCoordinator.finish(sessionID: event.id)
        if event.requiresHistoryRecord && !saved { reportRecordStorageIssue() }
        let snapshot = event.snapshot
        let wasBreak = !(snapshot.isFocusSession ?? true)
        activeSessionTaskID = nil
        activeSessionIdentity = nil

        // A distinct newer widget session is authoritative. This exact
        // completion still belongs to history, but must not reset its clock.
        if let latest = FocusWidgetSharedStore.readForMutation()?.snapshot, latest.supersedesCompletion(event) {
            restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
            if journal != nil && (saved || !event.requiresHistoryRecord) {
                FocusWidgetSharedStore.acknowledgePendingCompletions([event.id])
            }
            reconcileLiveActivityAfterRestore()
            return
        }
        if event.completedNaturally {
            hapticSuccessTrigger += 1
            if completionNotificationManager.shouldPlayForegroundSound(enabled: soundEnabled,
                sessionID: event.id, completedAt: snapshot.sessionCompletedAt) { UISounds.playCompletion(id: selectedSoundID) }
        } else {
            hapticMediumTrigger += 1
        }

        if wasBreak {
            isBreakMode = false
            withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
                isRunning = false; isPaused = false
                targetEndDate = nil; sessionStartDate = nil; accumulatedElapsedSeconds = 0
                if let selectedTask { applyTaskPlan(selectedTask) }
                else { resetToFocusMinutes() }
            }
        } else {
            withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
                isRunning = false; isPaused = false
                targetEndDate = nil; sessionStartDate = nil; accumulatedElapsedSeconds = 0
                if let selectedTask {
                    applyTaskPlan(selectedTask)
                } else if snapshot.taskID != nil {
                    restoreOrdinaryFocusPlan()
                } else if mode == .countdown {
                    let mins = max(1, focusMinutes)
                    remainingSeconds = mins * 60; totalSessionSeconds = mins * 60
                } else { elapsedSeconds = 0 }
            }
        }
        // Acknowledgement still requires the actual idle plan and durable
        // history. The already committed exact journal can independently
        // retire its old projected Activity if the effective owner permits.
        if syncHomeWidget(ending: event) {
            if journal != nil && (saved || !event.requiresHistoryRecord) {
                FocusWidgetSharedStore.acknowledgePendingCompletions([event.id])
            }
            publishFinishedActivity(event)
        } else {
            pendingIdlePublication = event
            if let journal {
                FocusLiveActivityCoordinator.finishJournaled(journal, langRaw: appLanguage.rawValue,
                    showCompleted: journal.completedNaturally)
            }
            reportRecordStorageIssue()
        }
    }

    private func publishFinishedActivity(_ event: FocusWidgetPendingCompletion) {
        let snapshot = event.snapshot
        FocusLiveActivityCoordinator.finish(sessionID: event.id,
            completedNaturally: event.completedNaturally, modeRaw: snapshot.modeRaw,
            title: snapshot.title, colorHex: snapshot.colorHex, totalSeconds: snapshot.totalSeconds,
            recordedSeconds: event.recordedSeconds, langRaw: appLanguage.rawValue,
            showCompleted: event.completedNaturally)
    }

    private func syncTimerWithClock() {
        guard isRunning, !isPaused else { return }
        let now = Date()
        if mode == .countdown {
            guard let end = targetEndDate else { return }
            let left = Int(ceil(end.timeIntervalSince(now)))
            if left > 0 { remainingSeconds = left }
            else { remainingSeconds = 0; finishSession(completedNaturally: true) }
        } else {
            guard let start = sessionStartDate else { return }
            elapsedSeconds = max(0, Int(now.timeIntervalSince(start)))
        }
    }

    private func handleTick() {
        // The absolute dates keep counting in the system Widget/Island.
        // A background LiveActivityIntent can run in this app process while
        // the old foreground @State still contains a now-paused deadline.
        // Only reconcile the UI clock after foreground commands are drained.
        guard didLoadData, scenePhase == .active else { return }
        syncTimerWithClock()
    }

    private func loadDataIfNeeded() {
        guard !didLoadData else { return }
        didLoadData = true
#if canImport(UIKit)
        FocusBackgroundPhotoImport.cleanupAbandonedCopies()
#endif
        // Unavailable glass is a runtime fallback, never a stored choice.
        // Retain explicit material selections across OS upgrades.
        mottoDraft = customMotto
        if let savedTheme = Color(hex: themeHex) { customThemeColor = savedTheme }
        if let savedBg = Color(hex: bgHex), !bgHex.isEmpty { customBgColor = savedBg }
        if !isRunning && !isPaused {
            let safeMins = max(1, focusMinutes)
            wheelHours = safeMins / 60; wheelMinutes = safeMins % 60
            totalSessionSeconds = safeMins * 60; remainingSeconds = totalSessionSeconds
        }
        loadRecordHistoryIfNeeded()
#if DEBUG
        // XCTest launch arguments may parse JSON as a property list instead of
        // a String. Use a private base64 fixture only in a debug test process.
        if let fixture = ProcessInfo.processInfo.environment["FOCUSCLOCK_UI_HISTORY_B64"],
           let data = Data(base64Encoded: fixture),
           let decoded = try? JSONDecoder().decode([SessionRecord].self, from: data) {
            records = decoded
        }
#endif
        loadTaskBoardIfNeeded()
        // Clear obsolete derived health cache; history and explicit manual choices stay intact.
        readinessSnapshotJSON = ""
        if let data = moriIndividualStateJSON.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(MoriIndividualState.self, from: data) {
            moriIndividualState = decoded
        }
        if FocusWidgetSharedStore.readForMutation()?.wasStored == true {
            restoreTimerFromWidgetSnapshotIfNeeded(allowInactive: true)
        } else {
            restoreTimerFromWidgetSnapshotIfNeeded()
        }
        if selectedTaskID == nil && activeSessionTaskID == nil && !isBreakMode {
            if ordinaryFocusMinutes == 0 { rememberOrdinaryFocusPlan() }
            else if FocusWidgetSharedStore.readForMutation()?.wasStored != true && !isRunning && !isPaused {
                restoreOrdinaryFocusPlan()
            }
        }
#if canImport(UIKit)
        loadBackgroundGalleryIfNeeded()
#endif
    }

    private func loadBackgroundGalleryIfNeeded() {
#if canImport(UIKit)
        if !bgGalleryReady {
            let raw = UserDefaults.standard.object(forKey: "zilvzhong.v7.savedBgImagesJSON")
            guard raw == nil || raw is String,
                  let data = ((raw as? String) ?? "[]").data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([SavedBgImageItem].self, from: data),
                  Set(decoded.map(\.id)).count == decoded.count else { return }
            // Establish the durable index first. Neither an image read error
            // nor a temporarily inaccessible file silently removes its entry.
            savedBgImages = decoded
            bgGalleryReady = true
        }
        // Prioritize the actual selected background, not every original file.
        // No persistence/index changes occur during this render-only decode.
        if !activeBgImageID.isEmpty, activeBackgroundPhoto?.id != activeBgImageID,
           bgPhotoLoadGate.selection == nil,
           let item = savedBgImages.first(where: { $0.id == activeBgImageID }),
           bgPhotoLoadGate.canAcceptThumbnail(id: item.id, filename: item.filename, currentFilename: item.filename) {
            selectBackgroundPhoto(item, initiatedByUser: false)
        }
        guard bgThumbnailTask == nil else { return }
        var previewItems = Array(savedBgImages.prefix(FocusBackgroundPhotoBudget.maximumThumbnailCount))
        if let active = savedBgImages.first(where: { $0.id == activeBgImageID }),
           !previewItems.contains(where: { $0.id == active.id }) {
            if previewItems.count == FocusBackgroundPhotoBudget.maximumThumbnailCount { previewItems.removeLast() }
            previewItems.append(active)
        }
        let missing = previewItems.filter {
            bgThumbnailCache[$0.id] == nil &&
            bgPhotoLoadGate.canAcceptThumbnail(id: $0.id, filename: $0.filename, currentFilename: $0.filename)
        }
        guard !missing.isEmpty else { return }
        let generation = UUID()
        bgThumbnailToken = generation
        bgThumbnailTask = Task {
            defer {
                if bgThumbnailToken == generation {
                    bgThumbnailToken = nil
                    bgThumbnailTask = nil
                }
            }
            for item in missing {
                guard !Task.isCancelled, bgThumbnailToken == generation else { return }
                guard bgPhotoLoadGate.canAcceptThumbnail(id: item.id, filename: item.filename,
                                                         currentFilename: currentBackgroundFilename(id: item.id)),
                      let url = BackgroundGalleryStore.fileURL(for: item.filename) else { continue }
                let thumbnail = await FocusBackgroundPhotoDecoder.shared.thumbnail(at: url)
                guard !Task.isCancelled, bgThumbnailToken == generation else { return }
                if let thumbnail, bgThumbnailCache[item.id] == nil {
                    // This checks the exact current file and the physical-delete
                    // tombstone again, including retryable index write failures.
                    cacheBackgroundThumbnail(thumbnail.image, for: item)
                }
            }
        }
#endif
    }

    private func reportRecordStorageIssue() {
        if scenePhase == .active && !recordWarningPresented {
            recordWarningPresented = true
            recordRemovalAwaitingSync = false
            showRecordStorageWarning = true
        }
    }

    private func reportRecordRemovalBlocked() {
        guard scenePhase == .active else { return }
        recordWarningPresented = true
        recordRemovalAwaitingSync = true
        showRecordStorageWarning = true
    }

    private func loadRecordHistoryIfNeeded() {
        guard !focusRecordsReady, Date() >= nextRecordRetryAt else { return }
        do {
            let loaded = try FocusRecordStore.live().load(SessionRecord.self)
            damagedRecordSource = loaded.damaged
            records = loaded.values
            focusRecordsReady = true
            nextRecordRetryAt = .distantPast
            recordWarningPresented = false
        } catch {
            // A forbidden/locked/corrupt file is not an empty history.
            // Refuse to overwrite it; pending timer events stay independent.
            nextRecordRetryAt = Date().addingTimeInterval(4)
            reportRecordStorageIssue()
        }
    }

    private func retryRecordPersistence() {
        nextRecordRetryAt = .distantPast
        nextTaskRetryAt = .distantPast
        recordWarningPresented = false
        recordRemovalAwaitingSync = false
        loadTaskBoardIfNeeded()
        _ = commitPendingTimerTaskDuration()
        if let blocked = blockedLocalCompletion {
            finishSession(completedNaturally: blocked.completedNaturally)
        } else {
            loadRecordHistoryIfNeeded()
            handleWidgetCommand()
        }
        _ = flushOrdinaryWheelPublication(explicitBoundary: true)
    }

    @discardableResult
    private func saveRecords(_ proposed: [SessionRecord]? = nil) -> Bool {
        guard focusRecordsReady else { reportRecordStorageIssue(); return false }
        guard Date() >= nextRecordRetryAt else { return false }
        let values = proposed ?? records
        do {
            try FocusRecordStore.live().save(values, preserving: damagedRecordSource)
            records = values
            damagedRecordSource = nil
            nextRecordRetryAt = .distantPast
            recordWarningPresented = false
            return true
        } catch {
            nextRecordRetryAt = Date().addingTimeInterval(4)
            reportRecordStorageIssue()
            return false
        }
    }

    /// A committed row may be the only durable proof of a terminal
    /// timer while a raw idle publication is still being retried. The
    /// user's delete must not destroy both that proof and its journal.
    private func deleteRecord(_ id: UUID) -> Bool {
        guard focusRecordsReady else { reportRecordRemovalBlocked(); return false }
        handleWidgetCommand()
        guard records.contains(where: { $0.id == id }) else { return true }
        guard pendingIdlePublication?.id != id, blockedLocalCompletion?.id != id,
              FocusWidgetSharedStore.acknowledgeForHistoryRemoval(id) else {
            reportRecordRemovalBlocked()
            return false
        }
        let updated = records.filter { $0.id != id }
        guard saveRecords(updated) else { reportRecordRemovalBlocked(); return false }
        pendingLocalRecordDetails.removeValue(forKey: id)
        syncHomeWidget()
        return true
    }

    private func syncSelectedTaskAfterTaskMutation(previous: [FocusTask]) {
        guard let selectedTaskID else { return }
        let updatedTask = tasks.first { task in
            task.id == selectedTaskID && !task.isCompleted
        }
        guard let updatedTask else {
            self.selectedTaskID = nil
            if !isRunning && !isPaused { restoreOrdinaryFocusPlan() }
            return
        }
        // Loading the board, renaming A or editing B must not reset a
        // deliberately shortened round for A. While active only nextPlan
        // changes. The record always belongs to the original session.
        guard !isRunning, !isPaused,
              let original = previous.first(where: { $0.id == selectedTaskID }),
              original.mode != updatedTask.mode || original.estimatedMinutes != updatedTask.estimatedMinutes else { return }
        applyTaskPlan(updatedTask)
    }

    private func applyTaskPlan(_ updatedTask: FocusTask) {
        mode = updatedTask.mode
        focusMinutes = updatedTask.estimatedMinutes
        wheelHours = updatedTask.estimatedMinutes / 60
        wheelMinutes = updatedTask.estimatedMinutes % 60
        totalSessionSeconds = updatedTask.estimatedMinutes * 60
        remainingSeconds = totalSessionSeconds
        elapsedSeconds = 0
    }

    private func loadTaskBoardIfNeeded() {
        guard !taskBoardReady, Date() >= nextTaskRetryAt else { return }
        do {
            let loaded = try FocusRecordStore.taskBoard().load(FocusTask.self)
            tasks = loaded.values
            damagedTaskSource = loaded.damaged
            taskBoardReady = true
            nextTaskRetryAt = .distantPast
            if blockedLocalCompletion == nil, pendingIdlePublication == nil,
               let observed = FocusWidgetSharedStore.readForMutation(), observed.wasStored,
               (observed.snapshot.isRunning || observed.snapshot.isPaused || observed.snapshot.taskID != nil) {
                restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
            }
        } catch {
            nextTaskRetryAt = Date().addingTimeInterval(4)
            reportRecordStorageIssue()
        }
    }

    /// Task board, editor and timer all mutate the same verified collection.
    /// Do not dismiss an editor or animate a cell away for a failed write.
    private func commitTasks(_ proposed: [FocusTask], reportFailure: Bool = true) -> Bool {
        guard taskBoardReady, Date() >= nextTaskRetryAt else {
            if reportFailure { reportRecordStorageIssue() }
            return false
        }
        do {
            try FocusRecordStore.taskBoard().save(proposed, preserving: damagedTaskSource)
            tasks = proposed
            damagedTaskSource = nil
            nextTaskRetryAt = .distantPast
            if focusRecordsReady { recordWarningPresented = false }
            return true
        } catch {
            nextTaskRetryAt = Date().addingTimeInterval(2)
            if reportFailure { reportRecordStorageIssue() }
            return false
        }
    }

    private func saveTaskFromEditor(_ saved: FocusTask, editing: Bool) -> Bool {
        guard taskBoardReady else { return false }
        var proposed = tasks
        if editing {
            guard let index = proposed.firstIndex(where: { $0.id == saved.id }) else { return false }
            var updated = saved
            updated.isCompleted = proposed[index].isCompleted
            proposed[index] = updated
        } else {
            guard !proposed.contains(where: { $0.id == saved.id }) else { return false }
            proposed.insert(saved, at: 0)
        }
        // The editor owns its local failure alert and retains its draft.
        nextTaskRetryAt = .distantPast
        guard commitTasks(proposed, reportFailure: false) else { return false }
        if pendingTimerTaskID == saved.id {
            timerTaskDurationWork?.cancel()
            pendingTimerTaskID = nil; pendingTimerTaskMinutes = nil
        }
        return true
    }

    private func setTaskCompletion(_ id: UUID, _ completed: Bool) -> Bool {
        guard taskBoardReady else { reportRecordStorageIssue(); return false }
        var proposed = tasks
        guard let index = proposed.firstIndex(where: { $0.id == id }) else { return false }
        if proposed[index].isCompleted == completed { return true }
        proposed[index].isCompleted = completed
        guard commitTasks(proposed) else { return false }
        if completed && pendingTimerTaskID == id {
            timerTaskDurationWork?.cancel()
            pendingTimerTaskID = nil; pendingTimerTaskMinutes = nil
        }
        return true
    }

    private func deleteTask(_ id: UUID) -> Bool {
        guard taskBoardReady else { reportRecordStorageIssue(); return false }
        let proposed = tasks.filter { $0.id != id }
        guard proposed.count != tasks.count else { return true }
        guard commitTasks(proposed) else { return false }
        if pendingTimerTaskID == id {
            timerTaskDurationWork?.cancel()
            pendingTimerTaskID = nil; pendingTimerTaskMinutes = nil
        }
        return true
    }

    /// Only the ordinary, still-idle exact wheel choice is eligible for
    /// later publication. A task, temporary suggestion, mode or active
    /// Widget owner can supersede the ticket without losing the local plan.
    private var currentOrdinaryWheelMinutes: Int? {
        guard (1...720).contains(focusMinutes), selectedTaskID == nil, activeSessionTaskID == nil,
              !isRunning, !isPaused, !isBreakMode, mode == .countdown,
              totalSessionSeconds == focusMinutes * 60, remainingSeconds == totalSessionSeconds
        else { return nil }
        return focusMinutes
    }

    private func stageOrdinaryWheelPublication(minutes: Int) {
        guard currentOrdinaryWheelMinutes == minutes else { return }
        ordinaryWheelPublication.stage(minutes: minutes)
        scheduleOrdinaryWheelPublication()
    }

    private func scheduleOrdinaryWheelPublication() {
        ordinaryWheelPublicationWork?.cancel()
        ordinaryWheelPublicationWork = nil
        guard !isDraggingWheel, scenePhase == .active,
              let ticket = ordinaryWheelPublication.pending else { return }
        ordinaryWheelPublicationWork = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(320))
            guard !Task.isCancelled, ordinaryWheelPublication.pending == ticket else { return }
            _ = flushOrdinaryWheelPublication(explicitBoundary: false, ticket: ticket)
        }
    }

    @discardableResult
    private func flushOrdinaryWheelPublication(explicitBoundary: Bool,
                                               ticket supplied: FocusIdleWheelPublicationGate.Ticket? = nil) -> Bool {
        guard let ticket = supplied ?? ordinaryWheelPublication.pending else { return true }
        switch ordinaryWheelPublication.disposition(for: ticket, currentMinutes: currentOrdinaryWheelMinutes,
                dragging: isDraggingWheel, foreground: scenePhase == .active,
                explicitBoundary: explicitBoundary) {
        case .superseded:
            // A delayed callback must not discard a newer selection.
            if ordinaryWheelPublication.pending == ticket {
                ordinaryWheelPublication.discard(ticket)
                ordinaryWheelPublicationWork?.cancel(); ordinaryWheelPublicationWork = nil
            }
            return false
        case .wait:
            return false
        case .publish:
            ordinaryWheelPublicationWork?.cancel(); ordinaryWheelPublicationWork = nil
            // Reuses the real shared-store observed-owner guard, readback,
            // Widget reload and reminder reconciliation, only once settled.
            let committed = syncHomeWidget()
            if ordinaryWheelPublication.pending == ticket {
                if currentOrdinaryWheelMinutes != ticket.minutes {
                    ordinaryWheelPublication.discard(ticket)
                } else if committed {
                    // An unreadable board can require preserving an older
                    // linked shared plan. That was not this ticket.
                    reportRecordStorageIssue()
                }
                return false
            }
            return committed
        }
    }

    private func acknowledgeOrdinaryWheelPublication(_ snapshot: FocusWidgetSnapshot) {
        guard let ticket = ordinaryWheelPublication.pending,
              !snapshot.isRunning, !snapshot.isPaused, snapshot.taskID == nil,
              snapshot.modeRaw == "countdown", snapshot.isFocusSession == true,
              snapshot.nextPlan == nil, snapshot.restoreAfterFocusSeconds == nil,
              snapshot.frozenSeconds == snapshot.totalSeconds else { return }
        // Only the actual exact verified idle write may consume the ticket.
        if ordinaryWheelPublication.confirm(ticket, committedSeconds: snapshot.totalSeconds, verified: true) {
            ordinaryWheelPublicationWork?.cancel()
            ordinaryWheelPublicationWork = nil
        }
    }

    private func cancelOrdinaryWheelPublication() {
        ordinaryWheelPublicationWork?.cancel(); ordinaryWheelPublicationWork = nil
        ordinaryWheelPublication.cancel()
    }

    private func scheduleTimerTaskDurationCommit() {
        timerTaskDurationWork?.cancel()
        guard pendingTimerTaskID != nil else { return }
        timerTaskDurationWork = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(320))
            guard !Task.isCancelled, !isDraggingWheel else { return }
            if commitPendingTimerTaskDuration(), scenePhase == .active { syncHomeWidget() }
        }
    }

    @discardableResult
    private func commitPendingTimerTaskDuration() -> Bool {
        guard let id = pendingTimerTaskID, let minutes = pendingTimerTaskMinutes else { return true }
        timerTaskDurationWork?.cancel()
        timerTaskDurationWork = nil
        guard taskBoardReady else { reportRecordStorageIssue(); return false }
        guard let index = tasks.firstIndex(where: { $0.id == id && !$0.isCompleted }) else {
            pendingTimerTaskID = nil; pendingTimerTaskMinutes = nil
            return true
        }
        if tasks[index].estimatedMinutes != minutes {
            var proposed = tasks
            proposed[index].estimatedMinutes = minutes
            guard commitTasks(proposed) else { return false }
        }
        pendingTimerTaskID = nil; pendingTimerTaskMinutes = nil
        return true
    }

    private func rememberOrdinaryFocusPlan() {
        guard selectedTaskID == nil, activeSessionTaskID == nil, !isBreakMode else { return }
        ordinaryFocusMinutes = min(720, max(1, focusMinutes))
        ordinaryFocusModeRaw = mode.rawValue
    }

    private func restoreOrdinaryFocusPlan() {
        guard !isRunning && !isPaused else { return }
        mode = ClockMode(rawValue: ordinaryFocusModeRaw) ?? .countdown
        focusMinutes = min(720, max(1, ordinaryFocusMinutes > 0 ? ordinaryFocusMinutes : 25))
        wheelHours = focusMinutes / 60; wheelMinutes = focusMinutes % 60
        totalSessionSeconds = focusMinutes * 60
        remainingSeconds = totalSessionSeconds
        elapsedSeconds = 0
        isBreakMode = false
        pendingEndSessionID = nil
        targetEndDate = nil; sessionStartDate = nil; accumulatedElapsedSeconds = 0
    }

    private func unlinkIdleTask() {
        handleWidgetCommand()
        guard !isRunning && !isPaused, selectedTask != nil else { return }
        // A failed pending duration remains an identifiable draft for the
        // old task; it does not prevent ordinary focus or alter history.
        _ = commitPendingTimerTaskDuration()
        withAnimation(accessibilityReduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.8)) {
            selectedTaskID = nil
            showDurationWheel = false; isDraggingWheel = false
            restoreOrdinaryFocusPlan()
        }
        syncHomeWidget()
    }

}

// Build verification marker: repaired Claude button sizing implementation.

// MARK: - Preview
struct ContentView_Previews: PreviewProvider {
    static var previews: some View { ContentView() }
}
