import SwiftUI
import Combine
import PhotosUI
import WidgetKit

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

// MARK: - Live Activity Manager (Shared FocusActivityAttributes lives in FocusActivityAttributes.swift)

@MainActor
private enum FocusLiveActivityManager {
#if canImport(ActivityKit)
    private static var currentActivity: Any?
    @available(iOS 16.2, *)
    private static var typedActivity: Activity<FocusActivityAttributes>? {
        get {
            if let existing = currentActivity as? Activity<FocusActivityAttributes> { return existing }
            return Activity<FocusActivityAttributes>.activities.first
        }
        set { currentActivity = newValue }
    }
#endif
    static func start(mode: ClockMode, title: String, colorHex: String, totalSeconds: Int, endDate: Date?, startDate: Date?, langRaw: String) {
#if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        Task {
            for activity in Activity<FocusActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            let state = FocusActivityAttributes.ContentState(
                modeRaw: mode.rawValue, title: title, colorHex: colorHex,
                isPaused: false, isCompleted: false, totalSeconds: totalSeconds,
                endDate: endDate, startDate: startDate,
                frozenSeconds: mode == .countdown ? totalSeconds : 0,
                langRaw: langRaw
            )
            let attributes = FocusActivityAttributes(sessionID: UUID().uuidString)
            let content = ActivityContent(state: state, staleDate: endDate)
            do {
                let activity = try Activity.request(attributes: attributes, content: content, pushType: nil)
                typedActivity = activity
            } catch {}
        }
#endif
    }
    static func update(mode: ClockMode, title: String, colorHex: String, totalSeconds: Int, isPaused: Bool, endDate: Date?, startDate: Date?, frozenSeconds: Int, langRaw: String) {
#if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        guard let activity = typedActivity else { return }
        let state = FocusActivityAttributes.ContentState(
            modeRaw: mode.rawValue, title: title, colorHex: colorHex,
            isPaused: isPaused, isCompleted: false, totalSeconds: totalSeconds,
            endDate: isPaused ? nil : endDate, startDate: isPaused ? nil : startDate,
            frozenSeconds: frozenSeconds,
            langRaw: langRaw
        )
        let content = ActivityContent(state: state, staleDate: isPaused ? nil : endDate)
        Task { await activity.update(content) }
#endif
    }
    static func end(completedNaturally: Bool, mode: ClockMode, title: String, colorHex: String, totalSeconds: Int, recordedSeconds: Int, langRaw: String) {
#if canImport(ActivityKit)
        guard #available(iOS 16.2, *) else { return }
        let activities = Activity<FocusActivityAttributes>.activities
        guard !activities.isEmpty else { typedActivity = nil; return }
        let finalState = FocusActivityAttributes.ContentState(
            modeRaw: mode.rawValue, title: title, colorHex: colorHex,
            isPaused: false, isCompleted: completedNaturally, totalSeconds: totalSeconds,
            endDate: nil, startDate: nil, frozenSeconds: recordedSeconds,
            langRaw: langRaw
        )
        let finalContent = ActivityContent(state: finalState, staleDate: nil)
        let policy: ActivityUIDismissalPolicy = completedNaturally ? .after(Date().addingTimeInterval(4)) : .immediate
        Task {
            for activity in activities { await activity.end(finalContent, dismissalPolicy: policy) }
            typedActivity = nil
        }
#endif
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
    var adjustDuration: String { t(zh: "调节倒计时时长", en: "Adjust Duration", ko: "시간 조절", ja: "時間を調整", ru: "Длительность") }
    var done: String { t(zh: "完成", en: "Done", ko: "완료", ja: "完了", ru: "Готово") }
    var hourUnitShort: String { t(zh: "时", en: "h", ko: "시", ja: "時", ru: "ч") }
    var minuteUnitShort: String { t(zh: "分", en: "m", ko: "분", ja: "分", ru: "м") }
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
    var cancel: String { t(zh: "取消", en: "Cancel", ko: "취소", ja: "キャンセル", ru: "Отмена") }
    var save: String { t(zh: "保存", en: "Save", ko: "저장", ja: "保存", ru: "Сохранить") }
    var saved: String { t(zh: "已保存", en: "Saved", ko: "저장됨", ja: "保存済み", ru: "Сохранено") }
    var clear: String { t(zh: "清空", en: "Clear", ko: "지우기", ja: "クリア", ru: "Очистить") }
    var delete: String { t(zh: "删除", en: "Delete", ko: "삭제", ja: "削除", ru: "Удалить") }
    var swipeClear: String { t(zh: "删除", en: "Delete", ko: "삭제", ja: "削除", ru: "Удалить") }
    var taskEditAction: String { t(zh: "编辑", en: "Edit", ko: "편집", ja: "編集", ru: "Изменить") }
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
            zh: "知序希望读取 Apple 健康中的睡眠、静息心率、心率变异性（HRV）和活动能量，并可能读取过去 7 天的相关记录以建立个人基线。授权后，应用启动或从后台返回前台时会读取这些项目；你也可在沐芽健康卡片中手动重新读取。数据只在本机用于状态趋势与休息建议，不会写入 Apple 健康，也不会发送给沐芽 AI。不授权时，沐芽不会显示健康指标或基于健康数据的趋势与休息建议，但专注计时、任务和记录仍可使用。你可以选择暂不授权，之后再开启。",
            en: "Zhixu can read sleep, resting heart rate, heart-rate variability (HRV), and active energy from Apple Health, including relevant records from the previous 7 days for a personal baseline. After access is enabled, it reads these categories when the app opens or returns to the foreground; you can also refresh them manually from Mori's health cards. Data stays on this device for readiness trends and break suggestions; it is not written to Apple Health or sent to Mori AI. Without access, Mori won't show Health metrics or health-based trends and break suggestions, but timers, tasks and records remain available. You can decline now and enable access later from Mori.",
            ko: "知序는 Apple 건강에서 수면, 안정 시 심박수, 심박변이도(HRV), 활동 에너지 및 개인 기준선을 위한 최근 7일 관련 기록을 읽을 수 있습니다. 권한을 허용하면 앱을 열거나 백그라운드에서 다시 돌아올 때 해당 항목을 읽으며, Mori의 건강 카드에서 수동으로 다시 읽을 수도 있습니다. 데이터는 상태 추세와 휴식 제안을 위해 이 기기에서만 사용되며 Apple 건강에 기록되거나 Mori AI로 전송되지 않습니다. 권한이 없으면 건강 지표와 건강 데이터 기반 추세/휴식 제안은 표시되지 않지만 타이머, 작업, 기록은 계속 사용할 수 있습니다. 지금 거절해도 나중에 Mori에서 켤 수 있습니다.",
            ja: "知序は Apple ヘルスから睡眠、安静時心拍数、心拍変動（HRV）、アクティブエネルギー、および個人基準値用の過去7日間の関連記録を読み取ります。アクセスを許可すると、アプリの起動時またはバックグラウンドから戻ったときに読み取り、Moriの健康カードから手動で再読み込みできます。データは状態の傾向と休憩提案のため端末内だけで使用し、Apple ヘルスへの書き込みや Mori AI への送信は行いません。許可しない場合、健康指標や健康データに基づく傾向・休憩提案は表示されませんが、タイマー、タスク、記録は引き続き利用できます。後から Mori で有効にできます。",
            ru: "知序 может читать данные Apple Health: сон, пульс в покое, вариабельность сердечного ритма (HRV), активную энергию и соответствующие записи за последние 7 дней для личной базовой линии. После предоставления доступа приложение считывает эти категории при запуске или возвращении на передний план; их также можно обновить вручную в карточках здоровья Mori. Данные остаются на устройстве и используются для анализа состояния и рекомендаций по отдыху; они не записываются в Apple Health и не отправляются Mori AI. Без доступа Mori не показывает показатели здоровья и основанные на них тенденции/советы об отдыхе, но таймеры, задачи и записи остаются доступны. Доступ можно включить позже."
        )
    }
    var materialSection: String { t(zh: "界面材质", en: "Appearance", ko: "화면 재질", ja: "外観スタイル", ru: "Стиль") }
    var systemFollowHint: String { t(zh: "全局跟随系统材质与层级", en: "Follows system materials globally", ko: "시스템 재질을 전역으로 따릅니다", ja: "システムの外観に連動します", ru: "Следует системному стилю") }
    var currentMaterial: String { t(zh: "当前材质", en: "Current Style", ko: "현재 재질", ja: "現在のスタイル", ru: "Текущий стиль") }
    var mottoSection: String { t(zh: "自律格言", en: "Personal Motto", ko: "나의 다짐", ja: "マイ格言", ru: "Девиз") }
    var mottoPlaceholder: String { t(zh: "替代首页左上角「知序」标题", en: "Replaces the home title", ko: "홈 제목을 대체합니다", ja: "ホームのタイトルを置換", ru: "Заменяет заголовок") }
    var mottoHelp: String { t(zh: "这段文字会显示在首页左上角，用来替代应用名称；留空则显示默认标题。", en: "This text replaces the app name in the top-left corner of the home screen. Leave it blank to use the default title.", ko: "이 문구는 홈 화면 왼쪽 상단의 앱 이름을 대체합니다. 비워 두면 기본 제목이 표시됩니다.", ja: "ホーム画面左上のアプリ名を置き換えます。空欄の場合は既定のタイトルが表示されます。", ru: "Этот текст заменяет название приложения в левом верхнем углу главного экрана. Если оставить поле пустым, будет показан заголовок по умолчанию.") }
    var themeColorSection: String { t(zh: "主题颜色", en: "Theme Color", ko: "테마 색상", ja: "テーマカラー", ru: "Цвет темы") }
    var bgColorSection: String { t(zh: "背景颜色与图片", en: "Background", ko: "배경 및 이미지", ja: "背景と画像", ru: "Фон и фото") }
    var addPhoto: String { t(zh: "添加", en: "Add", ko: "추가", ja: "追加", ru: "Добавить") }
    var bgBlur: String { t(zh: "背景模糊", en: "Blur", ko: "배경 흐림", ja: "ぼかし", ru: "Размытие") }
    var languageSection: String { t(zh: "语言", en: "Language", ko: "언어", ja: "言語", ru: "Язык") }
    var customColor: String { t(zh: "自定义", en: "Custom", ko: "직접 선택", ja: "カスタム", ru: "Свой") }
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
    var moriChatPreparing: String { t(zh: "聊天消息发送至 AI 服务；健康数据不会发送。", en: "Chat messages go to the AI service; Health data is not sent.", ko: "채팅 메시지만 AI 서비스로 전송되며 건강 데이터는 전송되지 않습니다.", ja: "チャットメッセージのみAIサービスに送信され、健康データは送信されません。", ru: "В ИИ-сервис отправляются только сообщения чата; данные о здоровье не передаются.") }
    var moriAIConsentTitle: String { t(zh: "Mori AI 对话授权", en: "Mori AI chat permission", ko: "Mori AI 대화 권한", ja: "Mori AI チャットの許可", ru: "Разрешение на чат Mori AI") }
    var moriAIConsentGranted: String { t(zh: "已允许向当前 AI 服务发送聊天内容", en: "Chat content is allowed for the current AI service", ko: "현재 AI 서비스로 채팅 내용을 보내도록 허용됨", ja: "現在のAIサービスへのチャット送信を許可済み", ru: "Отправка сообщений в текущий ИИ-сервис разрешена") }
    var moriAIConsentPending: String { t(zh: "首次发送前会请求授权", en: "Permission is requested before the first message", ko: "첫 메시지 전 권한을 요청합니다", ja: "初回送信前に許可を確認します", ru: "Разрешение будет запрошено перед первой отправкой") }
    var moriAIConsentRevoke: String { t(zh: "撤销授权", en: "Revoke", ko: "권한 취소", ja: "許可を取り消す", ru: "Отозвать") }
    var moriAIConsentHint: String { t(zh: "发送前会说明聊天内容的处理方式。健康数据和专注记录不会随聊天消息发送；更换服务地址后需要重新授权。", en: "You will be told how chat content is processed before sending. Health data and focus records are not included. Changing the service URL requires new permission.", ko: "전송 전에 채팅 내용의 처리 방식을 안내합니다. 건강 데이터와 집중 기록은 전송되지 않으며 서비스 주소를 바꾸면 다시 허용해야 합니다.", ja: "送信前にチャット内容の処理方法を説明します。健康データや集中記録は送信されません。サービスURLを変更すると再度許可が必要です。", ru: "Перед отправкой будет объяснена обработка сообщений. Данные о здоровье и фокус-сессиях не отправляются. При смене адреса сервиса потребуется новое разрешение.") }
    var moriAIConsentDialogTitle: String { t(zh: "允许沐芽使用 AI 回复吗？", en: "Allow Mori to reply using AI?", ko: "Mori가 AI로 답변하도록 허용할까요?", ja: "MoriのAI返信を許可しますか？", ru: "Разрешить Mori отвечать с помощью ИИ?") }
    var moriAIConsentDialogMessage: String { t(zh: "你发送的消息及最近的对话上下文会发送到设置中的 Mori AI 服务，并由该服务转交给 DeepSeek 生成回复。健康数据、专注记录和设备数据不会随消息发送。你可以随时在设置中撤销授权。", en: "Your message and recent conversation context will be sent to the Mori AI service configured in Settings, which forwards them to DeepSeek. Health data, focus records and device data are not sent. You can revoke permission in Settings at any time.", ko: "메시지와 최근 대화 내용은 설정된 Mori AI 서비스로 전송되고 DeepSeek로 전달되어 답변을 생성합니다. 건강 데이터, 집중 기록 및 기기 데이터는 전송되지 않습니다. 설정에서 언제든 권한을 취소할 수 있습니다.", ja: "メッセージと直近の会話内容は、設定したMori AIサービスに送信され、DeepSeekに転送されて返信が生成されます。健康データ、集中記録、端末データは送信されません。許可は設定からいつでも取り消せます。", ru: "Ваше сообщение и недавний контекст беседы будут отправлены в настроенный сервис Mori AI, который передаст их DeepSeek для ответа. Данные о здоровье, фокус-сессиях и устройстве не отправляются. Разрешение можно отозвать в настройках.") }
    var moriAIConsentAgree: String { t(zh: "同意并发送", en: "Allow and send", ko: "허용하고 보내기", ja: "許可して送信", ru: "Разрешить и отправить") }
    var moriAIConsentCancel: String { t(zh: "暂不发送", en: "Not now", ko: "지금은 안 함", ja: "今は送信しない", ru: "Не сейчас") }
    var moriAIEndpointTitle: String { t(zh: "沐芽 AI 服务地址", en: "Mori AI service URL", ko: "Mori AI 서비스 주소", ja: "Mori AI サービス URL", ru: "Адрес сервиса Mori AI") }
    var moriAIEndpointPlaceholder: String { t(zh: "https://你的 Worker 地址", en: "https://your-worker-url", ko: "https://worker-주소", ja: "https://workerのURL", ru: "https://адрес-worker") }
    var moriAIEndpointHint: String { t(zh: "填写已部署的安全代理地址，不要填写 API Key。", en: "Enter your deployed secure proxy URL. Never enter an API key here.", ko: "배포한 보안 프록시 URL을 입력하세요. API Key는 입력하지 마세요.", ja: "デプロイ済みの安全なプロキシURLを入力してください。API Keyは入力しないでください。", ru: "Укажите URL защищённого прокси. Не вводите сюда API-ключ.") }
    var moriCloseLabel: String { t(zh: "关闭沐芽对话", en: "Close Mori", ko: "Mori 닫기", ja: "Moriを閉じる", ru: "Закрыть Mori") }
    var moriSendLabel: String { t(zh: "发送消息", en: "Send message", ko: "메시지 보내기", ja: "メッセージを送信", ru: "Отправить сообщение") }
    var moriSettingsTitle: String { t(zh: "Mori 行为", en: "Mori Behavior", ko: "Mori 행동", ja: "Mori の行動", ru: "Поведение Mori") }
    var moriQuietModeTitle: String { t(zh: "安静模式", en: "Quiet Mode", ko: "조용한 모드", ja: "静音モード", ru: "Тихий режим") }
    var moriQuietModeHint: String { t(zh: "减少自主动作，只保留安静陪伴；专注时始终不会主动打扰。", en: "Reduce autonomous gestures and keep Mori quietly present. Mori never interrupts an active focus session.", ko: "자율 동작을 줄이고 조용히 곁에 머뭅니다. 집중 중에는 방해하지 않습니다.", ja: "自発的な動きを減らし、静かに寄り添います。集中中に邪魔することはありません。", ru: "Меньше самостоятельных движений, больше спокойного присутствия. Во время фокуса Mori не отвлекает.") }
    var moriAutonomousTitle: String { t(zh: "自主动作", en: "Autonomous Gestures", ko: "자율 동작", ja: "自発的な動き", ru: "Самостоятельные жесты") }
    var moriAutonomousHint: String { t(zh: "允许沐芽在你暂时没有互动时，按自己的节奏观察、呼吸和活动。", en: "Let Mori observe, breathe, and move gently on its own when you're not interacting.", ko: "상호작용하지 않을 때 Mori가 스스로 관찰하고 호흡하며 움직이도록 합니다.", ja: "操作していないとき、Moriが自分のリズムで観察し、呼吸し、動けるようにします。", ru: "Позволяет Mori самостоятельно наблюдать, дышать и мягко двигаться, когда вы не взаимодействуете.") }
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
    var readinessApplySuggestion: String { t(zh: "按建议开始", en: "Start Suggested", ko: "추천 시작", ja: "提案で開始", ru: "По совету") }
    var readinessUseOriginal: String { t(zh: "按原计划", en: "Use Original", ko: "원래대로", ja: "元の計画", ru: "Как обычно") }
    var readinessAuto: String { t(zh: "自动", en: "Auto", ko: "자동", ja: "自動", ru: "Авто") }
    var readinessNoData: String { t(zh: "数据不足，按你平时节奏来", en: "Not enough data, use your usual pace", ko: "데이터 부족, 평소대로", ja: "データ不足、いつものペースで", ru: "Мало данных, обычный темп") }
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
    var statsHourlyTitle: String { t(zh: "本月专注时段分布", en: "Monthly Focus by Hour", ko: "월간 시간대별 집중", ja: "月間時間帯別の集中", ru: "По часам за месяц") }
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
    let horizontalMargin: CGFloat
    let timerControlMaxWidth: CGFloat
    let contentMaxWidth: CGFloat
    let dockMaxWidth: CGFloat
    let dialMinSize: CGFloat
    let dialMaxSize: CGFloat
    static func resolve(width: CGFloat, height: CGFloat, hSize: UserInterfaceSizeClass?) -> DeviceLayoutProfile {
        if hSize == .regular && width >= 768 {
            return DeviceLayoutProfile(horizontalMargin: 28, timerControlMaxWidth: 420, contentMaxWidth: 640, dockMaxWidth: 460, dialMinSize: 250, dialMaxSize: 340)
        }
        if width >= 540 {
            return DeviceLayoutProfile(horizontalMargin: 22, timerControlMaxWidth: 380, contentMaxWidth: 560, dockMaxWidth: 420, dialMinSize: 210, dialMaxSize: min(300, max(210, height * 0.42)))
        }
        return DeviceLayoutProfile(horizontalMargin: 20, timerControlMaxWidth: 360, contentMaxWidth: 520, dockMaxWidth: 400, dialMinSize: 200, dialMaxSize: 316)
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

private let maxSavedBgImages: Int = 8
private let fallbackAccentHex: String = "#0A84FF"

// MARK: - Background Storage

struct SavedBgImageItem: Identifiable, Codable, Equatable {
    let id: String
    var filename: String
}

private enum BackgroundGalleryStore {
    static var docsURL: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static func fileURL(for filename: String) -> URL { docsURL.appendingPathComponent(filename) }
#if canImport(UIKit)
    static func save(_ image: UIImage) -> SavedBgImageItem? {
        let maxDim: CGFloat = 1440
        let size = image.size
        let scale = min(1.0, maxDim / max(size.width, size.height))
        let targetSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: targetSize)) }
        guard let data = resized.jpegData(compressionQuality: 0.80) else { return nil }
        let id = UUID().uuidString
        let filename = "zilvzhong_bg_\(id).jpg"
        do { try data.write(to: fileURL(for: filename), options: .atomic); return SavedBgImageItem(id: id, filename: filename) }
        catch { return nil }
    }
    static func load(_ filename: String) -> UIImage? {
        let url = fileURL(for: filename)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        return image.preparingForDisplay() ?? image
    }
    static func delete(_ filename: String) { try? FileManager.default.removeItem(at: fileURL(for: filename)) }
#endif
}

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

#if canImport(UIKit)
extension UIImage {
    func isDarkImage(threshold: Double = 0.50) -> Bool {
        let width = 16, height = 16
        guard let cgImage = self.cgImage else { return false }
        var pixelData = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(data: &pixelData, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        func linear(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        var total = 0.0
        for i in stride(from: 0, to: pixelData.count, by: 4) {
            let r = Double(pixelData[i]) / 255.0, g = Double(pixelData[i+1]) / 255.0, b = Double(pixelData[i+2]) / 255.0
            total += 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
        }
        return (total / Double(width * height)) < threshold
    }
}
#endif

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

struct SpringCapsuleStyle<S: InsettableShape>: ButtonStyle {
    let shape: S
    let pressedScale: CGFloat
    init(shape: S = Capsule(), pressedScale: CGFloat = 0.96) { self.shape = shape; self.pressedScale = pressedScale }
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(shape)
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.74), value: configuration.isPressed)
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
    let text: String
    let countsDown: Bool
    let isDraggingWheel: Bool
    var body: some View {
        Text(text)
            .font(.system(size: text.count > 5 ? 44 : 60, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.primary)
            .contentTransition(.numericText(countsDown: countsDown))
            .animation(isDraggingWheel ? .spring(response: 0.26, dampingFraction: 0.86) : .spring(response: 0.48, dampingFraction: 0.82), value: text)
            .lineLimit(1).minimumScaleFactor(0.68).allowsTightening(true)
    }
}

// MARK: - Notification-Style Swipe Actions (Liquid Glass Preserved)

struct LiquidSwipeDeleteRow<RowContent: View>: View {
    let rowKey: String
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let interactiveContent: Bool
    let swipeMinimumDistance: CGFloat
    let horizontalIntentRatio: CGFloat
    let l10n: L10n
    @Binding var activeSwipedKey: String?
    let onTapCard: (() -> Void)?
    let onComplete: (() -> Void)?
    let onEdit: (() -> Void)?
    let completeTitle: String?
    let editTitle: String?
    let onConfirmDelete: () -> Void
    @ViewBuilder let content: () -> RowContent

    init(
        rowKey: String,
        useLiquidGlass: Bool,
        colorScheme: ColorScheme,
        interactiveContent: Bool = false,
        swipeMinimumDistance: CGFloat = 24,
        horizontalIntentRatio: CGFloat = 1.75,
        l10n: L10n,
        activeSwipedKey: Binding<String?>,
        onTapCard: (() -> Void)?,
        onComplete: (() -> Void)? = nil,
        onEdit: (() -> Void)? = nil,
        completeTitle: String? = nil,
        editTitle: String? = nil,
        onConfirmDelete: @escaping () -> Void,
        @ViewBuilder content: @escaping () -> RowContent
    ) {
        self.rowKey = rowKey
        self.useLiquidGlass = useLiquidGlass
        self.colorScheme = colorScheme
        self.interactiveContent = interactiveContent
        self.swipeMinimumDistance = swipeMinimumDistance
        self.horizontalIntentRatio = horizontalIntentRatio
        self.l10n = l10n
        self._activeSwipedKey = activeSwipedKey
        self.onTapCard = onTapCard
        self.onComplete = onComplete
        self.onEdit = onEdit
        self.completeTitle = completeTitle
        self.editTitle = editTitle
        self.onConfirmDelete = onConfirmDelete
        self.content = content
    }

    @State private var pullAmount: CGFloat = 0
    @State private var basePull: CGFloat = 0
    @State private var gestureOriginPull: CGFloat?
    @State private var measuredRowHeight: CGFloat = 64
    @State private var measuredRowWidth: CGFloat = 320
    @State private var isConfirmingDelete = false
    @State private var isDeleting = false
    @State private var confirmationResetTask: Task<Void, Never>?
    @State private var lightTrigger: Int = 0
    @State private var mediumTrigger: Int = 0
    @GestureState private var isDragging: Bool = false
    @Namespace private var swipeMorphNS

    // Compact notification-style delete surface; the card itself tracks the
    // finger continuously while this single action is progressively revealed.
    // The revealed delete key is a true peer of the row pill: it uses the
    // measured pill height for both dimensions instead of a wider, shorter button.
    private var actionDimension: CGFloat { max(1, measuredRowHeight.rounded(.toNearestOrAwayFromZero)) }
    private var actionHeight: CGFloat { actionDimension }
    private var actionWidth: CGFloat { actionDimension }
    private let actionGap: CGFloat = 8
    private var actionCount: CGFloat { 1 + (onComplete == nil ? 0 : 1) + (onEdit == nil ? 0 : 1) }
    private var actionStripWidth: CGFloat { actionWidth * actionCount + actionGap * (actionCount - 1) }
    private var openPull: CGFloat { actionStripWidth + actionGap }
    private var isOpen: Bool { activeSwipedKey == rowKey }
    private var actionShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: min(22, actionHeight * 0.23), style: .continuous)
    }
    private var revealProgress: CGFloat {
        min(1, max(0, (pullAmount - actionGap) / actionStripWidth))
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AppRadius.listRow, style: .continuous)
        ZStack(alignment: .trailing) {
            if pullAmount > 0.5 {
                HStack(spacing: actionGap) {
                    if let onComplete {
                        notificationAction(
                            title: completeTitle ?? l10n.done,
                            symbol: "checkmark",
                            tint: Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.045),
                            accessibilityTitle: completeTitle ?? l10n.done,
                            action: {
                                closeRow()
                                onComplete()
                            }
                        )
                    }
                    if let onEdit {
                        notificationAction(
                            title: editTitle ?? l10n.taskEditAction,
                            symbol: "pencil",
                            tint: Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.045),
                            accessibilityTitle: editTitle ?? l10n.taskEditAction,
                            action: {
                                closeRow()
                                onEdit()
                            }
                        )
                    }
                    notificationAction(
                        title: isConfirmingDelete ? l10n.confirmDelete : l10n.swipeClear,
                        symbol: "trash.fill",
                        tint: Color.red,
                        accessibilityTitle: isConfirmingDelete ? l10n.confirmDelete : l10n.swipeClear,
                        isDestructive: true
                    ) {
                        handleClearTap()
                    }
                }
                .frame(width: actionStripWidth, height: actionHeight)
                .opacity(Double(revealProgress) * (isDeleting ? 0 : 1))
                .allowsHitTesting(pullAmount > actionGap + 12 || isOpen)
                .accessibilityHidden(revealProgress == 0 && !isOpen)
                .zIndex(0)
            }

            content()
                .frame(maxWidth: .infinity)
                .adaptiveRoundedSurface(
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: colorScheme,
                    cornerRadius: AppRadius.listRow,
                    interactive: interactiveContent
                )
                .clipShape(shape)
                .background(GeometryReader { proxy in
                    Color.clear
                        .onAppear {
                            measuredRowHeight = proxy.size.height
                            measuredRowWidth = proxy.size.width
                        }
                        .onChange(of: proxy.size.height) { _, newValue in measuredRowHeight = newValue }
                        .onChange(of: proxy.size.width) { _, newValue in measuredRowWidth = newValue }
                })
                .adaptiveGlassID("card_\(rowKey)", in: swipeMorphNS, useLiquidGlass: useLiquidGlass)
                .contentShape(shape)
                .overlay(alignment: .trailing) {
                    // Notification-style brushed streaks: several fine highlights
                    // stretch from the moving card edge as the action rail is revealed.
                    ZStack(alignment: .trailing) {
                        Capsule()
                            .fill(LinearGradient(
                                colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.42 : 0.78),
                                    Color.white.opacity(0.04),
                                    Color.white.opacity(0.22)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ))
                            .frame(width: min(34, max(0, pullAmount * 0.18)), height: max(12, measuredRowHeight * 0.56))
                            .blur(radius: 4)
                        ForEach(0..<6, id: \.self) { index in
                            Capsule()
                                .fill(LinearGradient(
                                    colors: [
                                        Color.white.opacity(index.isMultiple(of: 2) ? 0.82 : 0.42),
                                        Color.white.opacity(0.04)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ))
                                .frame(
                                    width: min(26, max(0, pullAmount * (0.12 + CGFloat(index % 3) * 0.018))),
                                    height: index.isMultiple(of: 2) ? 1.2 : 0.7
                                )
                                .offset(x: CGFloat(index) * -1.8, y: CGFloat(index - 2) * 4)
                                .blur(radius: index.isMultiple(of: 2) ? 0.25 : 0.7)
                        }
                    }
                    .opacity(min(0.92, revealProgress * 1.15))
                    .offset(x: 9)
                    .allowsHitTesting(false)
                }
                .offset(x: -pullAmount)
                .scaleEffect(
                    x: 1 + min(0.045, max(0, pullAmount) / max(1, openPull) * 0.045),
                    y: 1,
                    anchor: .trailing
                )
                .opacity(isDeleting ? 0 : 1)
                .scaleEffect(isDeleting ? 0.985 : 1, anchor: .trailing)
                .onTapGesture {
                    if isOpen || pullAmount > 4 {
                        closeRow()
                    } else {
                        onTapCard?()
                    }
                }
                // Once a horizontal swipe is recognized, prevent the task's
                // nested Button from treating the same drag as a tap.
                .allowsHitTesting(!isDragging && pullAmount <= 4)
                .zIndex(1)
        }
        .adaptiveGlassContainer(useLiquidGlass: useLiquidGlass, spacing: 14)
        .frame(minHeight: 64)
        .compatHapticLight(lightTrigger)
        .compatHapticMedium(mediumTrigger)
        .allowsHitTesting(!isDeleting)
        // Observe horizontal intent without taking vertical drags away from the
        // parent ScrollView, including when the finger starts on the task pill.
        .simultaneousGesture(
            DragGesture(minimumDistance: swipeMinimumDistance, coordinateSpace: .local)
                .updating($isDragging) { value, state, _ in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    state = abs(dx) > abs(dy) * horizontalIntentRatio && abs(dx) > 8
                }
                .onChanged { value in
                    guard !isDeleting else { return }
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard abs(dx) > abs(dy) * horizontalIntentRatio,
                          abs(dx) > 8 || basePull > 0 else { return }

                    // Claim horizontal drags immediately. The same key is
                    // observed by the app-level edge-swipe recognizer, so a
                    // row swipe cannot also trigger tab navigation.
                    if activeSwipedKey != rowKey {
                        lightTrigger += 1
                        activeSwipedKey = rowKey
                    }

                    if gestureOriginPull == nil { gestureOriginPull = pullAmount }
                    let target = (gestureOriginPull ?? basePull) - dx
                    // Clamp the moving capsule at the exact action-rail reveal
                    // width. Over-dragging past this point used to slide the capsule
                    // over the delete button and visually cut the action surface.
                    pullAmount = min(max(target, 0), openPull)
                }
                .onEnded { value in
                    guard !isDeleting else { return }
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard abs(dx) > abs(dy) * horizontalIntentRatio,
                          abs(dx) > 12 else {
                        gestureOriginPull = nil
                        if activeSwipedKey == rowKey && pullAmount < 4 { closeRow() }
                        return
                    }

                    let origin = gestureOriginPull ?? basePull
                    let projected = origin - value.predictedEndTranslation.width
                    gestureOriginPull = nil
                    let threshold = origin > 0 ? 0.75 : 0.56
                    let shouldOpen = projected > openPull * threshold
                    if shouldOpen {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                            pullAmount = openPull
                            basePull = openPull
                        }
                    } else {
                        closeRow()
                    }
                }
        )
        .onChange(of: isDragging) { _, dragging in
            guard !isDeleting else { return }
            if !dragging {
                let target = isOpen ? openPull : 0
                if abs(pullAmount - target) > 0.5 || abs(basePull - target) > 0.5 {
                    withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.84, blendDuration: 0.12)) {
                        pullAmount = target
                        basePull = target
                    }
                }
            }
        }
        .onChange(of: activeSwipedKey) { _, newValue in
            if newValue != rowKey && !isDeleting && (pullAmount > 0 || isConfirmingDelete) {
                closeRow()
            }
        }
        .onDisappear {
            confirmationResetTask?.cancel()
        }
        .zIndex(isOpen || pullAmount > 0.5 ? 20 : 0)
    }

    private func notificationAction(
        title: String,
        symbol: String,
        tint: Color,
        accessibilityTitle: String,
        isDestructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isDestructive
                        ? focusSurfaceForeground(for: Color.red, useLiquidGlass: useLiquidGlass, colorScheme: colorScheme)
                        : (colorScheme == .dark ? Color.white : Color.primary))
                .frame(width: actionWidth, height: actionHeight)
                .adaptiveRoundedSurface(
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: colorScheme,
                    cornerRadius: AppRadius.listRow,
                    tint: isDestructive ? Color.red : tint,
                    tintOpacity: isDestructive ? 0.34 : 0.16,
                    interactive: interactiveContent
                )
        }
        .buttonStyle(.plain)
        .contentShape(actionShape)
        .accessibilityLabel(accessibilityTitle)
    }

    private func handleClearTap() {
        if isConfirmingDelete {
            deleteRow()
            return
        }

        lightTrigger += 1
        withAnimation(.spring(response: 0.28, dampingFraction: 0.76)) {
            isConfirmingDelete = true
        }
        confirmationResetTask?.cancel()
        confirmationResetTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled, !isDeleting else { return }
            withAnimation(.spring(response: 0.30, dampingFraction: 0.82)) {
                isConfirmingDelete = false
            }
        }
    }

    private func deleteRow() {
        guard !isDeleting else { return }
        confirmationResetTask?.cancel()
        mediumTrigger += 1
        withAnimation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.26)) {
            isConfirmingDelete = false
            isDeleting = true
            activeSwipedKey = nil
            pullAmount = measuredRowWidth + openPull
            basePull = pullAmount
        }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 270_000_000)
            withAnimation(.spring(response: 0.40, dampingFraction: 0.88)) {
                onConfirmDelete()
            }
        }
    }

    private func closeRow() {
        confirmationResetTask?.cancel()
        gestureOriginPull = nil
        withAnimation(.interactiveSpring(response: 0.30, dampingFraction: 0.86, blendDuration: 0.12)) {
            if activeSwipedKey == rowKey {
                activeSwipedKey = nil
            }
            isConfirmingDelete = false
            pullAmount = 0
            basePull = 0
        }
    }
}

// MARK: - Color Swatch Row

// MARK: - Color Swatch Row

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
                        ).contentShape(Capsule())
                    }
                    .buttonStyle(SpringCapsuleStyle())
                }
                ZStack {
                    swatchCapsuleLabel(
                        title: l10n.customColor,
                        dotColor: isCustomSelected ? (Color(hex: selectedHex) ?? customPickerColor) : customPickerColor,
                        selected: isCustomSelected
                    )
                    ColorPicker(l10n.customColor, selection: $customPickerColor, supportsOpacity: false)
                        .labelsHidden().colorMultiply(.clear)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Capsule())
                        .onChange(of: customPickerColor) { _, newColor in
                            if let hex = newColor.toHex() { selectedHex = hex; onSelectPreset?(); selectionTrigger += 1 }
                        }
                }
                .fixedSize().contentShape(Capsule())
            }
            .padding(.horizontal, 16).padding(.vertical, 6)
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
            item.tag = tab.rawValue; return item
        }
        if #available(iOS 17.0, *) { bar.traitOverrides.horizontalSizeClass = forceCompactTraits ? .compact : .unspecified }
        bar.tintColor = accentColor
        bar.selectedItem = bar.items?.first(where: { $0.tag == selectedTab.primaryDockTab.rawValue })
        return bar
    }
    func updateUIView(_ uiView: UITabBar, context: Context) {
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
    @Binding var selection: Int
    @Binding var isDragging: Bool
    let onLiveChange: (Int) -> Void

    private let rowHeight: CGFloat = 38
    @State private var internalSelection: Int = 0
    @State private var didInitialScroll: Bool = false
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
                                .font(.system(size: isSelected ? 20 : 17, weight: isSelected ? .semibold : .regular, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(isSelected ? Color.primary : Color.secondary.opacity(0.72))
                                .frame(maxWidth: .infinity)
                                .frame(height: rowHeight)
                                .id(value)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    guard value != internalSelection else { return }
                                    internalSelection = value
                                    selection = value
                                    onLiveChange(value)
                                    UISounds.wheelGearTick()
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                        proxy.scrollTo(value, anchor: .center)
                                    }
                                }
                        }

                        Color.clear.frame(height: rowHeight)
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollBounceBehavior(.basedOnSize)
                .modifier(LiveScrollTrackingModifier(
                    rowHeight: rowHeight,
                    range: range,
                    selection: $internalSelection,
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
                            withAnimation(.compatSnappy(duration: 0.18)) {
                                proxy.scrollTo(internalSelection, anchor: .center)
                            }
                        }
                )
                .onChange(of: wheelGestureActive) { _, active in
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
                    internalSelection = selection
                }
                .onChange(of: selection) { _, newValue in
                    guard newValue != internalSelection else { return }
                    internalSelection = newValue
                    if didInitialScroll {
                        withAnimation(.compatSnappy(duration: 0.22)) {
                            proxy.scrollTo(newValue, anchor: .center)
                        }
                    }
                }
                .task {
                    guard !didInitialScroll else { return }
                    didInitialScroll = true
                    internalSelection = selection
                    try? await Task.sleep(for: .milliseconds(20))
                    proxy.scrollTo(selection, anchor: .center)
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
    let onLiveChange: (Int) -> Void

    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content
                .onScrollGeometryChange(for: Int.self) { geo in
                    let offsetY = geo.contentOffset.y + geo.contentInsets.top
                    let index = Int(round(offsetY / rowHeight))
                    return max(range.lowerBound, min(range.upperBound, range.lowerBound + index))
                } action: { oldVal, newVal in
                    guard newVal != oldVal, newVal != selection else { return }
                    selection = newVal
                    onLiveChange(newVal)
                }
        } else {
            content
                .scrollPosition(id: Binding(
                    get: { Optional(selection) },
                    set: { newValue in
                        guard let newValue, newValue != selection else { return }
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
    let onLiveChange: (Int) -> Void
    let onDone: () -> Void
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(l10n.adjustDuration).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                Spacer()
                Button { onDone() } label: {
                    Text(l10n.done).font(.subheadline.weight(.semibold)).foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .frame(minWidth: 64, minHeight: 38)
                        .background(Capsule().fill(accentColor.opacity(0.16)))
                        .contentShape(Capsule())
                }
                .buttonStyle(SpringCapsuleStyle())
            }
            HStack(spacing: 10) {
#if canImport(UIKit)
                LegacyPickerBox(range: 0...12, unit: l10n.hourUnitShort, selection: $hours, isDragging: $isDraggingWheel) { newH in
                    onLiveChange(max(0, newH * 60 + minutes))
                }
                LegacyPickerBox(range: 0...59, unit: l10n.minuteUnitShort, selection: $minutes, isDragging: $isDraggingWheel) { newM in
                    onLiveChange(max(0, hours * 60 + newM))
                }
#endif
            }
        }
        .padding(16)
        .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: AppRadius.card)
    }
}

// MARK: - Frosted Dock

private struct FrostedEdgeDock: View {
    @Binding var selectedTab: DockTab
    let accentColor: Color
    let colorScheme: ColorScheme
    let l10n: L10n
    let maxWidth: CGFloat
    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color.primary.opacity(0.14)).frame(height: 0.5)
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
                        .foregroundStyle(isSelected ? accentColor : Color.secondary)
                        .frame(maxWidth: .infinity).padding(.top, 7).padding(.bottom, 5)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(SpringCapsuleStyle(shape: RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous), pressedScale: 0.94))
                }
            }
            .frame(maxWidth: maxWidth).frame(maxWidth: .infinity)
        }
        .background(alignment: .bottom) {
            Rectangle().fill(.ultraThinMaterial)
                .overlay((colorScheme == .dark ? Color.black : Color.white).opacity(0.32))
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

// MARK: - Custom Pie Chart (Clean Gap & Single-Slice Fix)

private struct CustomTodayPieChart: View {
    @Environment(\.colorScheme) private var colorScheme
    let records: [SessionRecord]
    let accentColor: Color
    let l10n: L10n
    let showsName: Bool
    private var totalSeconds: Int { records.reduce(0) { $0 + $1.durationSeconds } }
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let outerR = size / 2 - 6
            let innerR = outerR * 0.60
            let midR = (outerR + innerR) / 2
            let lineWidth = outerR - innerR
            let gapDegrees: Double = records.count > 1 ? 2.5 : 0
            ZStack {
                Canvas { context, _ in
                    guard totalSeconds > 0 else { return }
                    var startDeg = -90.0
                    for rec in records {
                        let fraction = Double(rec.durationSeconds) / Double(totalSeconds)
                        let sweepDeg = 360.0 * fraction
                        let color = Color(hex: rec.colorHex) ?? accentColor
                        if records.count == 1 {
                            let ringRect = CGRect(x: center.x - midR, y: center.y - midR, width: midR * 2, height: midR * 2)
                            context.stroke(Path(ellipseIn: ringRect), with: .color(color), lineWidth: lineWidth)
                        } else {
                            let halfGap = min(gapDegrees / 2.0, sweepDeg * 0.15)
                            let s = Angle.degrees(startDeg + halfGap)
                            let e = Angle.degrees(startDeg + sweepDeg - halfGap)
                            var arc = Path()
                            arc.addArc(center: center, radius: midR, startAngle: s, endAngle: e, clockwise: false)
                            context.stroke(arc, with: .color(color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                        }
                        if fraction >= 0.08 {
                            let midAngle = Angle.degrees(startDeg + sweepDeg / 2.0)
                            let p = CGPoint(x: center.x + midR * cos(midAngle.radians), y: center.y + midR * sin(midAngle.radians))
                            let label = showsName ? rec.title : l10n.formatShortDuration(rec.durationSeconds)
                            let resolved = context.resolve(Text(label).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(focusContrastForeground(for: color, colorScheme: colorScheme)))
                            context.draw(resolved, at: p, anchor: .center)
                        }
                        startDeg += sweepDeg
                    }
                }.frame(width: geo.size.width, height: geo.size.height)
                VStack(spacing: 3) {
                    Text(showsName ? l10n.chartNameLabel : l10n.chartDurationValue).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Text(showsName ? l10n.chartSessionCount(records.count) : l10n.formatShortDuration(totalSeconds))
                        .font(.system(size: 17, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(.primary).lineLimit(1).minimumScaleFactor(0.75)
                }.position(center)
            }
        }.frame(height: 224)
    }
}

// MARK: - Readiness Engine (Normalized Weights)

enum ReadinessEngine {
    static func evaluate(_ s: ReadinessSignals) -> ReadinessSnapshot {
        let computedScore = score(s)
        let level: ReadinessLevel = computedScore < 45 ? .low : (computedScore > 72 ? .high : .moderate)
        let reasonText = reason(s)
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
    private static func reason(_ s: ReadinessSignals) -> String {
        var parts: [String] = []
        if let r = s.sleepRatio {
            let pct = Int((r - 1.0) * 100)
            parts.append(pct < -10 ? "睡眠比平时少 \(abs(pct))%" : "睡眠接近平时")
        }
        if let d = s.rhrDelta, d > 5 { parts.append("静息心率比平时高 \(Int(d)) bpm") }
        if let h = s.hrvRatio, h < 0.8 { parts.append("HRV 低于平时") }
        if let l = s.yesterdayLoad, l > 1.4 { parts.append("昨天活动量偏高") }
        return parts.isEmpty ? "数据接近你平时基线" : parts.joined(separator: "，")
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
    @Published var snapshot: ReadinessSnapshot?
    @Published var latestSignals: ReadinessSignals?
    @Published var hasRequestedAuthorization: Bool = false
    @Published var isAvailable: Bool = false
    @Published var lastRefresh: Date?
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
        guard HKHealthStore.isHealthDataAvailable() else { return false }
        let generation = refreshGeneration
        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
            // A user may disable access while the system sheet is open.
            // Ignore the late completion if the request was invalidated.
            guard generation == refreshGeneration else { return false }
            // A successful request is not proof that HealthKit read access was granted.
            self.hasRequestedAuthorization = true
            UserDefaults.standard.set(true, forKey: authorizationRequestedKey)
            return true
        } catch {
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
        guard isAvailable, hasRequestedAuthorization, activeRefreshID == nil else { return }
        let refreshID = UUID()
        activeRefreshID = refreshID
        defer {
            if activeRefreshID == refreshID { activeRefreshID = nil }
        }
        let generation = refreshGeneration
        let hkStore = self.store
        async let sleepL = Self.querySleepLastNight(store: hkStore)
        async let sleepM = Self.querySleepMedian7Days(store: hkStore)
        async let rhrT = Self.queryRestingHeartRateToday(store: hkStore)
        async let rhrM = Self.queryRestingHeartRateMedian7Days(store: hkStore)
        async let hrvT = Self.queryHRVToday(store: hkStore)
        async let hrvM = Self.queryHRVMedian7Days(store: hkStore)
        async let actY = Self.queryYesterdayActivity(store: hkStore)
        async let actM = Self.queryActivityMedian7Days(store: hkStore)
        let (sL, sM, rT, rM, hT, hM, aY, aM) = await (sleepL, sleepM, rhrT, rhrM, hrvT, hrvM, actY, actM)
        guard generation == refreshGeneration, activeRefreshID == refreshID else { return }
        let signals = ReadinessSignals(
            sleepRatio: (sL != nil && sM != nil && sM! > 0) ? sL! / sM! : nil,
            rhrDelta: (rT != nil && rM != nil) ? rT! - rM! : nil,
            hrvRatio: (hT != nil && hM != nil && hM! > 0) ? hT! / hM! : nil,
            yesterdayLoad: (aY != nil && aM != nil && aM! > 0) ? aY! / aM! : nil,
            sleepHours: sL,
            restingHeartRateBPM: rT,
            hrvMilliseconds: hT,
            yesterdayActiveEnergyKcal: aY
        )
        self.latestSignals = signals
        guard signals.hasReadableMetrics else {
            self.snapshot = nil
            self.lastRefresh = Date()
            return
        }
        guard signals.hasEnoughForReadiness else {
            self.snapshot = nil
            self.lastRefresh = Date()
            return
        }
        let snap = ReadinessEngine.evaluate(signals)
        self.snapshot = snap
        self.lastRefresh = Date()
#endif
    }

    func clear() {
        // Invalidate in-flight HealthKit queries so they cannot repopulate cleared data.
        refreshGeneration &+= 1
        activeRefreshID = nil
        latestSignals = nil
        snapshot = nil
        hasRequestedAuthorization = false
        UserDefaults.standard.set(false, forKey: authorizationRequestedKey)
        lastRefresh = nil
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

    nonisolated private static func querySleepLastNight(store: HKHealthStore) async -> Double? {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
        let calendar = Calendar.current
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .hour, value: -6, to: startOfToday) ?? startOfToday
        let end = calendar.date(byAdding: .hour, value: 12, to: startOfToday) ?? now
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKCategorySample] else { continuation.resume(returning: nil); return }
                let intervals = samples.compactMap { sleepInterval(for: $0) }
                let total = SleepIntervalMerger.totalDuration(intervals)
                continuation.resume(returning: total > 0 ? total / 3600 : nil)
            }
            store.execute(q)
        }
    }
    nonisolated private static func querySleepMedian7Days(store: HKHealthStore) async -> Double? {
        guard let type = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
        let calendar = Calendar.current
        let end = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -7, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKCategorySample] else { continuation.resume(returning: nil); return }
                var daily: [Date: [DateInterval]] = [:]
                for sample in samples {
                    guard let interval = sleepInterval(for: sample) else { continue }
                    let day = calendar.startOfDay(for: sample.startDate)
                    daily[day, default: []].append(interval)
                }
                let vals = daily.values
                    .map { SleepIntervalMerger.totalDuration($0) / 3600 }
                    .filter { $0 > 0 }
                continuation.resume(returning: BaselineMath.median(vals, minimumCount: 3))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryRestingHeartRateToday(store: HKHealthStore) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else { return nil }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: 1, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { _, samples, _ in
                guard let s = samples?.first as? HKQuantitySample else { continuation.resume(returning: nil); return }
                continuation.resume(returning: s.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute())))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryRestingHeartRateMedian7Days(store: HKHealthStore) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else { return nil }
        let end = Calendar.current.startOfDay(for: Date())
        let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKQuantitySample], !samples.isEmpty else { continuation.resume(returning: nil); return }
                var daily: [Date: [Double]] = [:]
                for sample in samples {
                    let value = sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                    guard value > 0 else { continue }
                    let day = Calendar.current.startOfDay(for: sample.startDate)
                    daily[day, default: []].append(value)
                }
                continuation.resume(returning: BaselineMath.medianOfDailySamples(daily, minimumDays: 3))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryHRVToday(store: HKHealthStore) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return nil }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: 1, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { _, samples, _ in
                guard let s = samples?.first as? HKQuantitySample else { continuation.resume(returning: nil); return }
                continuation.resume(returning: s.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli)))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryHRVMedian7Days(store: HKHealthStore) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN) else { return nil }
        let end = Calendar.current.startOfDay(for: Date())
        let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKSampleQuery(sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                guard let samples = samples as? [HKQuantitySample], !samples.isEmpty else { continuation.resume(returning: nil); return }
                var daily: [Date: [Double]] = [:]
                for sample in samples {
                    let value = sample.quantity.doubleValue(for: HKUnit.secondUnit(with: .milli))
                    guard value > 0 else { continue }
                    let day = Calendar.current.startOfDay(for: sample.startDate)
                    daily[day, default: []].append(value)
                }
                continuation.resume(returning: BaselineMath.medianOfDailySamples(daily, minimumDays: 3))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryYesterdayActivity(store: HKHealthStore) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else { return nil }
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -1, to: startOfToday) ?? startOfToday
        let predicate = HKQuery.predicateForSamples(withStart: start, end: startOfToday, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, stats, _ in
                guard let sum = stats?.sumQuantity() else { continuation.resume(returning: nil); return }
                continuation.resume(returning: sum.doubleValue(for: .kilocalorie()))
            }
            store.execute(q)
        }
    }
    nonisolated private static func queryActivityMedian7Days(store: HKHealthStore) async -> Double? {
        guard let type = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else { return nil }
        let calendar = Calendar.current
        let end = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -7, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let q = HKStatisticsCollectionQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum, anchorDate: start, intervalComponents: DateComponents(day: 1))
            q.initialResultsHandler = { _, collection, _ in
                guard let collection = collection else { continuation.resume(returning: nil); return }
                var vals: [Double] = []
                collection.enumerateStatistics(from: start, to: end) { stat, _ in
                    if let sum = stat.sumQuantity() { vals.append(sum.doubleValue(for: .kilocalorie())) }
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
    let onInteract: (Int) -> Void
    var captureTransitionTarget: Bool = false
    private let buddyWidth: CGFloat = 142
    private let buddyHeight: CGFloat = 126
    // Keep the particle renderer alive for the brief response phase so its
    // spring field gathers into the single resting orb before the handoff.
    private var isParticlePhase: Bool {
        chatPhase == .thinking || chatPhase == .responding
    }

    var body: some View {
        ZStack {
            // Keep both renderers mounted and geometrically aligned. The Metal
            // field starts at the same orb silhouette, separates under its spring,
            // and gathers before the solid orb is revealed again.
            MoriOrbView(
                isActive: isActive,
                action: action,
                chatPhase: chatPhase,
                motionIntensity: motionIntensity,
                energyBand: energyBand,
                captureTransitionTarget: captureTransitionTarget
            )
            .opacity(isParticlePhase ? 0 : 1)

            MoriParticleView(
                action: action, chatPhase: chatPhase, energyBand: energyBand,
                motionIntensity: motionIntensity, isActive: isActive,
                isFocusActive: isFocusActive, prefersReducedCadence: false
            )
            .opacity(isParticlePhase ? 1 : 0)
        }
        .animation(.easeInOut(duration: 0.68), value: isParticlePhase)
        .frame(width: buddyWidth, height: buddyHeight)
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

/// Mori's calm default form: a single continuous sphere.
/// The Metal particle body is reserved for entrance and active thinking.
private struct MoriOrbView: View {
    var isActive: Bool
    var action: MoriAction?
    var chatPhase: MoriChatPhase
    var motionIntensity: Double
    var energyBand: MoriEnergyBand
    var captureTransitionTarget: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var actionEpoch: Double = 0
    @State private var phaseEpoch: Double = 0

    private let gazeTargets: [(Double, Double)] = [
        (0.35, -0.35), (0.60, -0.50), (-0.50, -0.30),
        (-0.20, 0.30), (0.10, 0.05), (0.70, 0.10)
    ]
    private let scaleTargets: [Double] = [1.0, 1.012, 0.997, 1.006]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isActive || reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let actionElapsed = max(0, time - actionEpoch)
            let phaseElapsed = max(0, time - phaseEpoch)
            let actionSpring = exp(-4.8 * actionElapsed) * sin(actionElapsed * 13.0)
            let responseSpring = exp(-4.2 * phaseElapsed) * sin(phaseElapsed * 12.0)
            let energyMotion = energyBand == .high ? 1.18 : (energyBand == .low ? 0.72 : 1.0)
            let intensity = max(0.18, min(1.0, motionIntensity)) * energyMotion

            let gazeInterval = 3.2
            let gazeIndex = Int(time / gazeInterval)
            let gazeElapsed = time - Double(gazeIndex) * gazeInterval
            let previousGaze = gazeTargets[(gazeIndex - 1 + gazeTargets.count) % gazeTargets.count]
            let currentGaze = gazeTargets[gazeIndex % gazeTargets.count]
            let isObserving = action == .observe || action == .curiousLook
            let gazeX = CGFloat(
                springValue(from: previousGaze.0, to: currentGaze.0, elapsed: gazeElapsed) * 2.6
                + (isObserving ? 0.22 : 0)
                + (chatPhase == .thinking ? 0.08 : 0)
            )
            let gazeY = CGFloat(
                springValue(from: previousGaze.1, to: currentGaze.1, elapsed: gazeElapsed) * 2.1
                - (isObserving ? 0.16 : 0)
                + (chatPhase == .failed ? 0.10 : 0)
            )

            let scaleInterval = 4.2
            let scaleIndex = Int(time / scaleInterval)
            let scaleElapsed = time - Double(scaleIndex) * scaleInterval
            let previousScale = scaleTargets[(scaleIndex - 1 + scaleTargets.count) % scaleTargets.count]
            let currentScale = scaleTargets[scaleIndex % scaleTargets.count]
            let springScale = springValue(from: previousScale, to: currentScale, elapsed: scaleElapsed)
            let breathing = sin(time * (energyBand == .low ? 0.38 : 0.62)) * 0.0035 * intensity
            let stretch = action == .stretch ? 1.0 : 0.0
            let touch = action == .acknowledgeTouch ? 1.0 : 0.0
            let rest = action == .rest ? 1.0 : 0.0
            let response = chatPhase == .responding ? 1.0 : 0.0
            let failure = chatPhase == .failed ? 1.0 : 0.0

            let bodyScaleXBase: Double = 1.0 + (springScale - 1.0) * 0.75 + breathing
            let bodyScaleXAction: Double = actionSpring * 0.022 * intensity
            let bodyScaleXStretch: Double = stretch * (0.025 + actionSpring * 0.018)
            let bodyScaleXTouch: Double = touch * (0.045 + actionSpring * 0.025)
            let bodyScaleXResponse: Double = response * max(0.0, responseSpring) * 0.035
            let bodyScaleXValue: Double = bodyScaleXBase - bodyScaleXAction
                + bodyScaleXStretch + bodyScaleXTouch + bodyScaleXResponse
            let bodyScaleX = CGFloat(bodyScaleXValue)

            let responseExpansion: Double = max(0.0, responseSpring)
            let bodyScaleYSpring: Double = springScale + breathing * 0.8
            let bodyScaleYAction: Double = actionSpring * 0.018 * intensity
            let bodyScaleYStretch: Double = stretch * (0.040 - actionSpring * 0.025)
            let bodyScaleYResponse: Double = response * responseExpansion * 0.045
            let bodyScaleYFailure: Double = failure * responseExpansion * 0.012
            let bodyScaleYValue: Double = bodyScaleYSpring + bodyScaleYAction
                + bodyScaleYStretch - touch * 0.022 - rest * 0.012
                + bodyScaleYResponse - bodyScaleYFailure
            let bodyScaleY = CGFloat(bodyScaleYValue)
            let drift = CGFloat(sin(time * 0.42) * 1.2 * intensity)
            let rotation = actionSpring * 1.8 * intensity
                + (isObserving ? sin(time * 0.72) * 1.2 : 0)

            let automaticBlink = pow(max(0.0, sin(time * 0.78 + 1.35)), 28.0)
            let actionBlink = action == .blink
                ? exp(-10.0 * actionElapsed) * max(0, sin(actionElapsed * 18.0))
                : 0
            let blink = CGFloat(max(automaticBlink, actionBlink))

            Circle()
                .fill(Color.black)
                .overlay {
                    HStack(spacing: 12) {
                        Capsule().fill(Color.white)
                            .frame(width: 7, height: 21)
                            .scaleEffect(x: 1, y: max(0.045, 1.0 - blink * 0.985))
                            .rotationEffect(.degrees(-20))
                        Capsule().fill(Color.white)
                            .frame(width: 7, height: 21)
                            .scaleEffect(x: 1, y: max(0.045, 1.0 - blink * 0.985))
                            .rotationEffect(.degrees(-20))
                    }
                    .offset(x: 7 + gazeX, y: -9 + gazeY)
                }
                .frame(width: 112, height: 112)
                .background {
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: MoriHeroFramePreferenceKey.self,
                            value: captureTransitionTarget
                                ? proxy.frame(in: .named("focusclock-mori-wave"))
                                : .zero
                        )
                    }
                }
                .scaleEffect(x: max(0.92, bodyScaleX), y: max(0.92, bodyScaleY))
                .offset(y: drift + CGFloat(actionSpring * 1.8 * intensity))
                .rotationEffect(.degrees(rotation))
                .shadow(color: Color.black.opacity(0.18), radius: 14, x: 0, y: 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            let now = Date().timeIntervalSinceReferenceDate
            actionEpoch = now
            phaseEpoch = now
        }
        .onChange(of: action) { _, _ in
            actionEpoch = Date().timeIntervalSinceReferenceDate
        }
        .onChange(of: chatPhase) { _, _ in
            phaseEpoch = Date().timeIntervalSinceReferenceDate
        }
        .accessibilityHidden(true)
    }

    /// Damped spring response using the reference Grok Bot constants (k=170, d=18).
    private func springValue(from: Double, to: Double, elapsed: Double) -> Double {
        let stiffness = 170.0
        let damping = 18.0
        let omega = sqrt(stiffness)
        let dampingRatio = damping / (2.0 * omega)
        let dampedOmega = omega * sqrt(1.0 - dampingRatio * dampingRatio)
        let decay = exp(-dampingRatio * omega * elapsed)
        let response = cos(dampedOmega * elapsed)
            + (dampingRatio * omega / dampedOmega) * sin(dampedOmega * elapsed)
        return to + (from - to) * decay * response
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

private struct MoriHealthMetric: Identifiable {
    let id: String
    let title: String
    let value: String
    let detail: String
}

private struct MoriDetailSpaceView: View {
    let action: MoriAction
    let accentColor: Color
    let l10n: L10n
    let recentFocusMinutes: Double
    let motionIntensity: Double
    let isActive: Bool
    let isFocusActive: Bool
    let sessionCount: Int
    let healthSignals: ReadinessSignals?
    let healthAccessRequested: Bool
    let onRequestHealthAccess: () -> Void
    let onDisableHealthAccess: () -> Void
    let aiEndpoint: String
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    @Binding var conversation: [MoriChatMessage]
    let chatPhase: MoriChatPhase
    let energyBand: MoriEnergyBand
    let chatError: String?
    let onInteract: (Int) -> Void
    let onSendMessage: (String) -> Void
    let onSubmitConversation: () -> Void
    let onCancelConversation: () -> Void
    let onClose: () -> Void

    @State private var draftMessage: String = ""
    @FocusState private var chatInputFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("mori.chat.conversation.v1") private var conversationJSON: String = "[]"
    @AppStorage("focusclock.mori.ai.chatConsentEndpoint.v1") private var consentedAIEndpoint: String = ""
    @State private var showAIConsent = false
    @State private var pendingAIAction: PendingAIAction?
    @State private var isStackingHealthCards = false
    @State private var isAbsorbingHealthCards = false
    @State private var healthCardAbsorptionTask: Task<Void, Never>?

    private enum PendingAIAction {
        case send(String)
        case retry
    }

    private var isConversationMode: Bool {
        !isStackingHealthCards && !isAbsorbingHealthCards &&
            (!conversation.isEmpty || chatPhase != .idle || chatError != nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button { onClose() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(Color.primary.opacity(0.07)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(l10n.moriCloseLabel)
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)

            if isConversationMode && !isAbsorbingHealthCards {
                conversationStage
                    .transition(.opacity.combined(with: .scale(scale: 0.975, anchor: .top)))
            } else {
                expandedStage
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            chatComposer
        }
        .onAppear {
            if conversation.isEmpty,
               let data = conversationJSON.data(using: .utf8),
               let saved = try? JSONDecoder().decode([MoriChatMessage].self, from: data) {
                conversation = saved
            }
        }
        .onChange(of: conversation) { _, messages in
            if let data = try? JSONEncoder().encode(messages),
               let json = String(data: data, encoding: .utf8) {
                conversationJSON = json
            }
        }
        .onDisappear {
            healthCardAbsorptionTask?.cancel()
            healthCardAbsorptionTask = nil
            isStackingHealthCards = false
            isAbsorbingHealthCards = false
        }
        .confirmationDialog(
            l10n.moriAIConsentDialogTitle,
            isPresented: $showAIConsent,
            titleVisibility: .visible
        ) {
            Button(l10n.moriAIConsentAgree) { grantAIConsentAndContinue() }
            Button(l10n.moriAIConsentCancel, role: .cancel) { pendingAIAction = nil }
        } message: {
            Text(l10n.moriAIConsentDialogMessage)
        }
    }

    private var expandedStage: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 18) {
                ZStack {
                    FocusBuddyView(
                        l10n: l10n,
                        action: action,
                        motionIntensity: motionIntensity,
                        isActive: isActive,
                        isFocusActive: isFocusActive,
                        chatPhase: isAbsorbingHealthCards ? .thinking : .idle,
                        energyBand: energyBand,
                        onInteract: onInteract,
                        captureTransitionTarget: true
                    )
                    .frame(width: 156, height: 156)
                    .contentShape(Circle())
                    .scaleEffect(isAbsorbingHealthCards ? 1.035 : 1)
                    .animation(.spring(response: 0.42, dampingFraction: 0.72), value: isAbsorbingHealthCards)

                    if isAbsorbingHealthCards {
                        MoriBlackHoleEffect()
                            .frame(width: 142, height: 142)
                            .transition(.opacity.combined(with: .scale(scale: 0.25)))
                            .allowsHitTesting(false)
                            .zIndex(2)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 164)
                .padding(.top, 8)

                healthMetricsSection
                    .padding(.horizontal, 20)
                    .padding(.bottom, 22)
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.spring(response: 0.52, dampingFraction: 0.78), value: isAbsorbingHealthCards)
    }

    private var conversationStage: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 20) {
                    FocusBuddyView(
                        l10n: l10n,
                        action: action,
                        motionIntensity: motionIntensity,
                        isActive: isActive,
                        isFocusActive: isFocusActive,
                        chatPhase: chatPhase,
                        energyBand: energyBand,
                        onInteract: onInteract
                    )
                    .frame(width: 150, height: 150)
                    .padding(.top, 10)

                    // Keep the four health cards available while chatting; switching
                    // to conversation mode must not make the health panel disappear.
                    healthMetricsSection
                        .padding(.horizontal, 20)

                    ForEach(conversation) { message in
                        HStack(alignment: .bottom) {
                            if message.role == "user" { Spacer(minLength: 52) }
                            Text(message.content)
                                .font(.body)
                                .foregroundStyle(.primary)
                                .textSelection(.enabled)
                                .padding(.horizontal, 17)
                                .padding(.vertical, 13)
                                .background(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .fill(message.role == "user" ? accentColor.opacity(0.13) : Color.primary.opacity(0.065))
                                )
                            if message.role == "assistant" { Spacer(minLength: 52) }
                        }
                        .frame(maxWidth: .infinity)
                        .transition(
                            .asymmetric(
                                insertion: .move(edge: message.role == "user" ? .trailing : .leading)
                                    .combined(with: .opacity)
                                    .combined(with: .scale(scale: 0.94)),
                                removal: .opacity
                            )
                        )
                    }
                    .animation(.spring(response: 0.46, dampingFraction: 0.82), value: conversation.count)

                    if chatPhase == .thinking {
                        HStack(spacing: 9) {
                            ProgressView().controlSize(.small)
                            Text(localized(zh: "沐芽正在思考…", en: "Mori is thinking…", ko: "모리가 생각하고 있어요…", ja: "沐芽が考えています…", ru: "Мори думает…"))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button(localized(zh: "取消", en: "Cancel", ko: "취소", ja: "キャンセル", ru: "Отмена")) {
                                onCancelConversation()
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                        }
                        .padding(.horizontal, 4)
                    }

                    if let chatError {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text(chatError)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Button(localized(zh: "重试", en: "Retry", ko: "다시 시도", ja: "再試行", ru: "Повторить")) {
                                retryLastMessage()
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                        }
                    }
                    Color.clear.frame(height: 1).id("mori-chat-bottom")
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 18)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: conversation.count) { _, _ in
                withAnimation(.easeOut(duration: 0.22)) {
                    proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                }
            }
            .onChange(of: chatPhase) { _, phase in
                if phase == .thinking || phase == .responding {
                    withAnimation(.easeOut(duration: 0.22)) {
                        proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                    }
                }
            }
            .onChange(of: chatInputFocused) { _, focused in
                if focused {
                    withAnimation(.easeOut(duration: 0.22)) {
                        proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                    }
                }
            }
            .onChange(of: draftMessage) { _, _ in
                // Keep the composer and the newest conversation content visible
                // while a multiline draft grows above the keyboard.
                withAnimation(.easeOut(duration: 0.16)) {
                    proxy.scrollTo("mori-chat-bottom", anchor: .bottom)
                }
            }
        }
    }

    private var chatComposer: some View {
        VStack(spacing: 7) {
            // Keep the data-handling note visible at rest, but give the user's
            // draft more room while the keyboard is presented.
            if !chatInputFocused {
                Text(l10n.moriChatPreparing)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .transition(.opacity)
            }

            HStack(alignment: .center, spacing: 10) {
                TextField(
                    chatPhase == .thinking
                        ? localized(zh: "思考中…", en: "Solving…", ko: "생각 중…", ja: "考え中…", ru: "Думаю…")
                        : l10n.moriChatPlaceholder,
                    text: $draftMessage,
                    axis: .vertical
                )
                    .font(.subheadline)
                    .lineLimit(1...3)
                    .focused($chatInputFocused)
                    .submitLabel(.send)
                    .onSubmit(sendMessage)
                    .textFieldStyle(.plain)
                    .layoutPriority(1)
                    .accessibilityLabel(l10n.moriChatPlaceholder)

                Button(action: sendMessage) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: colorScheme))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(accentColor))
                }
                .buttonStyle(.plain)
                .disabled(isStackingHealthCards || isAbsorbingHealthCards || chatPhase == .thinking || draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(isStackingHealthCards || isAbsorbingHealthCards || chatPhase == .thinking || draftMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
                .accessibilityLabel(l10n.moriSendLabel)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .scaleEffect(chatInputFocused ? 1.012 : 1)
            .animation(.spring(response: 0.32, dampingFraction: 0.78), value: chatInputFocused)
            .adaptiveCapsuleSurface(
                useLiquidGlass: useLiquidGlass,
                colorScheme: colorScheme,
                interactive: true
            )
            .overlay {
                Capsule().strokeBorder(
                    Color.white.opacity(colorScheme == .dark ? 0.16 : 0.38),
                    lineWidth: 0.7
                )
                .allowsHitTesting(false)
            }
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.20 : 0.08), radius: 14, y: 5)
        }
        .padding(.horizontal, 18)
        .padding(.top, 9)
        .padding(.bottom, 8)
        .frame(maxWidth: 756)
        .frame(maxWidth: .infinity)
    }

    private var healthMetricsSection: some View {
        let metrics = availableHealthMetrics
        let hasReadableHealthData = !metrics.isEmpty
        let healthAvailabilityTitle = metrics.count == 4
            ? localized(zh: "数据可用", en: "Data available", ko: "데이터 사용 가능", ja: "データ利用可能", ru: "Данные доступны")
            : localized(zh: "部分数据可用", en: "Some data available", ko: "일부 데이터 사용 가능", ja: "一部データ利用可能", ru: "Доступны некоторые данные")
        func value(_ id: String, fallback: String) -> String {
            metrics.first(where: { $0.id == id })?.value ?? fallback
        }
        func detail(_ id: String) -> String {
            metrics.first(where: { $0.id == id })?.detail ?? localized(
                zh: "等待可用数据", en: "No data yet", ko: "데이터 대기 중", ja: "データ待ち", ru: "Нет данных"
            )
        }

        return VStack(spacing: 10) {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                spacing: 12
            ) {
                healthMetricTile(
                    title: localized(zh: "健康状态", en: "Health", ko: "건강", ja: "健康", ru: "Здоровье"),
                    value: !healthAccessRequested ? "••••" : (hasReadableHealthData ? healthAvailabilityTitle : localized(zh: "暂无数据", en: "No data yet", ko: "데이터 없음", ja: "データなし", ru: "Нет данных")),
                    detail: !healthAccessRequested
                        ? localized(zh: "授权后查看", en: "Unlock with access", ko: "권한 필요", ja: "許可が必要", ru: "Нужен доступ")
                        : (hasReadableHealthData
                            ? localized(zh: "当前可读取的设备数据", en: "Readable device data", ko: "읽을 수 있는 기기 데이터", ja: "読み取り可能なデータ", ru: "Доступные данные устройства")
                            : localized(zh: "尚无可读取样本", en: "No readable samples yet", ko: "읽을 수 있는 샘플 없음", ja: "読み取り可能なサンプルなし", ru: "Нет доступных образцов"))
                )
                .modifier(MoriStackSuctionEffect(stacking: isStackingHealthCards, absorbing: isAbsorbingHealthCards, x: 74, y: -158, delay: 0.00))
                healthMetricTile(
                    title: localized(zh: "心率", en: "Heart", ko: "심박수", ja: "心拍", ru: "Пульс"),
                    value: healthAccessRequested ? value("resting-heart-rate", fallback: "— bpm") : "••••",
                    detail: healthAccessRequested ? detail("resting-heart-rate") : localized(zh: "静息心率", en: "Resting heart rate", ko: "안정 시 심박수", ja: "安静時心拍数", ru: "Пульс в покое")
                )
                .modifier(MoriStackSuctionEffect(stacking: isStackingHealthCards, absorbing: isAbsorbingHealthCards, x: -74, y: -158, delay: 0.10))
                healthMetricTile(
                    title: localized(zh: "睡眠时长", en: "Sleep time", ko: "수면 시간", ja: "睡眠時間", ru: "Сон"),
                    value: healthAccessRequested ? value("sleep", fallback: "— h") : "••••",
                    detail: healthAccessRequested ? detail("sleep") : localized(zh: "昨夜睡眠", en: "Last night", ko: "지난밤", ja: "昨夜", ru: "Прошлая ночь")
                )
                .modifier(MoriStackSuctionEffect(stacking: isStackingHealthCards, absorbing: isAbsorbingHealthCards, x: 74, y: -270, delay: 0.20))
                healthMetricTile(
                    title: "HRV",
                    value: healthAccessRequested ? value("hrv", fallback: "— ms") : "••••",
                    detail: healthAccessRequested ? detail("hrv") : localized(zh: "心率变异性", en: "Heart rate variability", ko: "심박 변이도", ja: "心拍変動", ru: "Вариабельность пульса")
                )
                .modifier(MoriStackSuctionEffect(stacking: isStackingHealthCards, absorbing: isAbsorbingHealthCards, x: -74, y: -270, delay: 0.30))
            }
            .zIndex(1)
            .blur(radius: healthAccessRequested ? 0 : 4)
            .accessibilityHidden(!healthAccessRequested)

            if !healthAccessRequested {
                VStack(spacing: 8) {
                    Image(systemName: "lock.heart.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                    Text(localized(
                        zh: "授权 Apple 健康后查看数据",
                        en: "Allow Apple Health to view metrics",
                        ko: "Apple 건강 접근 허용", ja: "Apple ヘルスへのアクセスを許可", ru: "Разрешите доступ к Apple Health"
                    ))
                    .font(.caption.weight(.semibold))
                    Button(action: onRequestHealthAccess) {
                        Text(localized(zh: "授予权限", en: "Grant access", ko: "권한 허용", ja: "アクセスを許可", ru: "Разрешить"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: colorScheme))
                            .padding(.horizontal, 15)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(accentColor))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .background(Color.clear)
            } else if metrics.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "heart.text.square")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                    Text(localized(
                        zh: "暂时没有可读取的健康数据",
                        en: "No readable health data yet",
                        ko: "읽을 수 있는 건강 데이터가 없습니다",
                        ja: "読み取れる健康データがありません",
                        ru: "Нет доступных данных о здоровье"
                    ))
                    .font(.caption.weight(.semibold))
                    Text(localized(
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
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity)
                .background(Color.clear)
            }

            if healthAccessRequested {
                HStack {
                    Text(localized(zh: "数据仅在本机用于状态趋势", en: "Health data stays on this device", ko: "건강 데이터는 기기에만 저장", ja: "健康データは端末内で処理", ru: "Данные остаются на устройстве"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(action: onDisableHealthAccess) {
                        Text(localized(zh: "停止读取", en: "Stop", ko: "중지", ja: "停止", ru: "Стоп"))
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 2)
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

    private func healthMetricTile(title: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.38), value: value)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
        .padding(12)
        .adaptiveRoundedSurface(
            useLiquidGlass: useLiquidGlass,
            colorScheme: colorScheme,
            cornerRadius: 18
        )
        .phaseAnimator([false, true]) { content, phase in
            content
                .offset(y: phase ? -1.8 : 1.8)
                .scaleEffect(phase ? 1.004 : 0.996)
        } animation: { _ in
            .easeInOut(duration: 2.6).repeatForever(autoreverses: true)
        }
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
        let message = draftMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty,
              chatPhase != .thinking,
              !isStackingHealthCards,
              !isAbsorbingHealthCards else { return }
        guard consentedAIEndpoint == aiEndpoint else {
            pendingAIAction = .send(message)
            showAIConsent = true
            return
        }
        performSend(message)
    }

    private func retryLastMessage() {
        guard chatPhase != .thinking,
              conversation.last?.role == "user" else { return }
        guard consentedAIEndpoint == aiEndpoint else {
            pendingAIAction = .retry
            showAIConsent = true
            return
        }
        onSubmitConversation()
    }

    private func grantAIConsentAndContinue() {
        consentedAIEndpoint = aiEndpoint
        guard let action = pendingAIAction else { return }
        pendingAIAction = nil
        switch action {
        case .send(let message):
            performSend(message)
        case .retry:
            onSubmitConversation()
        }
    }

    private func performSend(_ message: String) {
        guard !isStackingHealthCards, !isAbsorbingHealthCards, chatPhase != .thinking else { return }
        conversation.append(MoriChatMessage(role: "user", content: message))
        draftMessage = ""
        onSendMessage(message)
        // First gather the four independent metrics into one compact stack,
        // then send that stack through Mori's gravitational vortex.
        withAnimation(.spring(response: 0.42, dampingFraction: 0.74)) {
            isStackingHealthCards = true
        }

        healthCardAbsorptionTask?.cancel()
        let absorptionDuration = reduceMotion ? 0.80 : 1.28
        healthCardAbsorptionTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 460_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.52, dampingFraction: 0.72)) {
                isStackingHealthCards = false
                isAbsorbingHealthCards = true
            }

            // The AI request starts only after the staggered card suction has
            // completed, so Mori does not enter the thinking state prematurely.
            try? await Task.sleep(nanoseconds: UInt64(absorptionDuration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.24)) {
                isAbsorbingHealthCards = false
                isStackingHealthCards = false
            }
            onSubmitConversation()
            healthCardAbsorptionTask = nil
        }
    }

}

private struct MoriStackSuctionEffect: ViewModifier {
    let stacking: Bool
    let absorbing: Bool
    let x: CGFloat
    let y: CGFloat
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var suctionProgress: Float = 0

    func body(content: Content) -> some View {
        let progress = suctionProgress
        return content
            .visualEffect { effect, _ in
                effect.distortionEffect(
                    ShaderLibrary.default.moriCardSuction(
                        .float(progress),
                        .float(Float(delay))
                    ),
                    maxSampleOffset: CGSize(width: 180, height: 180)
                )
            }
            .rotation3DEffect(
                .degrees(stacking ? (x > 0 ? -18 : 18) : (absorbing ? (x > 0 ? 48 : -48) : 0)),
                axis: (x: 0.15, y: 1, z: 0)
            )
            .rotationEffect(.degrees(stacking ? (x > 0 ? -7 : 7) : (absorbing ? (x > 0 ? 24 : -24) : 0)))
            .scaleEffect(stacking ? 0.72 : (absorbing ? 0.035 : 1), anchor: .center)
            .offset(
                x: stacking ? (x > 0 ? 58 : -58) : (absorbing ? x : 0),
                y: stacking ? (y < -200 ? -38 : 38) : (absorbing ? y : 0)
            )
            .blur(radius: stacking ? 1.5 : (absorbing ? 13 : 0))
            .opacity(absorbing ? 0 : 1)
            .zIndex(stacking ? (delay == 0.30 ? 4 : delay == 0.20 ? 3 : delay == 0.10 ? 2 : 1) : 0)
            .animation(
                reduceMotion
                    ? .easeOut(duration: 0.22)
                    : .spring(response: stacking ? 0.46 : 0.62, dampingFraction: stacking ? 0.72 : 0.78).delay(delay * 0.35),
                value: stacking
            )
            .animation(
                reduceMotion
                    ? .easeOut(duration: 0.25)
                    : .timingCurve(0.18, 0.72, 0.22, 1, duration: 0.78).delay(delay),
                value: absorbing
            )
            .onChange(of: absorbing) { _, newValue in
                withAnimation(
                    reduceMotion
                        ? .easeOut(duration: 0.25)
                        : .timingCurve(0.18, 0.72, 0.22, 1, duration: 0.78).delay(delay)
                ) {
                    suctionProgress = newValue ? 1 : 0
                }
            }
    }
}

private struct MoriBlackHoleEffect: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotating = false
    @State private var pulsing = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            .black,
                            .black.opacity(0.98),
                            Color.white.opacity(0.055),
                            .clear
                        ],
                        center: .center,
                        startRadius: 7,
                        endRadius: 72
                    )
                )
                .frame(width: 132, height: 132)
                .scaleEffect(pulsing ? 1.07 : 0.88)

            // A thin, tilted accretion disk makes the singularity readable
            // without adding a second character or a colored halo to Mori.
            ForEach(0..<3, id: \.self) { index in
                Ellipse()
                    .trim(from: 0.06 + Double(index) * 0.13, to: 0.94 - Double(index) * 0.10)
                    .stroke(
                        AngularGradient(
                            colors: [
                                .clear,
                                Color.white.opacity(0.12),
                                Color.white.opacity(index == 0 ? 0.92 : 0.48),
                                Color.gray.opacity(0.35),
                                .clear
                            ],
                            center: .center
                        ),
                        style: StrokeStyle(
                            lineWidth: index == 0 ? 2.2 : 1.0,
                            lineCap: .round
                        )
                    )
                    .frame(width: CGFloat(84 + index * 20), height: CGFloat(42 + index * 10))
                    .rotationEffect(.degrees(rotating ? 360 : 0))
                    .rotation3DEffect(
                        .degrees(index == 1 ? 68 : -54),
                        axis: (x: 1, y: 0.22, z: 0)
                    )
                    .opacity(0.92 - Double(index) * 0.20)
            }

            // Fine particles spiral inward continuously, then disappear into
            // the black center. This is the visible gravitational flow.
            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: reduceMotion)) { timeline in
                Canvas { context, size in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                    for index in 0..<58 {
                        let seed = Double(index) / 58.0
                        let phase = 1.0 - ((seed + time * 0.34).truncatingRemainder(dividingBy: 1.0))
                        let radius = 17.0 + phase * 48.0
                        let angle = seed * .pi * 2.0 + time * 1.15 + phase * 2.65
                        let point = CGPoint(
                            x: center.x + cos(angle) * radius,
                            y: center.y + sin(angle) * radius * 0.48
                        )
                        let dot = CGFloat(1.0 + phase * 1.25)
                        let rect = CGRect(x: point.x - dot * 0.5, y: point.y - dot * 0.5, width: dot, height: dot)
                        context.fill(
                            Path(ellipseIn: rect),
                            with: .color(.white.opacity(0.18 + (1.0 - phase) * 0.68))
                        )
                    }
                }
            }
            .allowsHitTesting(false)

            Circle()
                .fill(Color.black)
                .frame(width: 48, height: 48)
                .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.9), radius: 12)
                .scaleEffect(pulsing ? 1.13 : 0.88)
        }
        .compositingGroup()
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.linear(duration: 2.4).repeatForever(autoreverses: false)) {
                rotating = true
            }
            withAnimation(.easeInOut(duration: 0.34).repeatForever(autoreverses: true)) {
                pulsing = true
            }
        }
    }
}
private struct ReadinessCard: View {
    let snapshot: ReadinessSnapshot?
    let manualLevel: ReadinessLevel?
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let accentColor: Color
    let l10n: L10n
    let onApplySuggestion: (Int) -> Void
    let onUseOriginal: () -> Void
    let onManualSelect: (ReadinessLevel?) -> Void
    @State private var showManualPicker: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text(l10n.readinessCardTitle).font(.headline.weight(.semibold)).foregroundStyle(.primary)
                Spacer()
                if let level = effectiveLevel {
                    Text(l10n.readinessLevelLabel(level))
                        .font(.caption.weight(.semibold)).foregroundStyle(focusContrastForeground(for: levelColor(level), colorScheme: colorScheme))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(levelColor(level)))
                }
            }

            Text(effectiveReason).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let sug = effectiveSuggestion {
                Text(sug).font(.subheadline.weight(.medium)).foregroundStyle(.primary)
            }

            HStack(spacing: 8) {
                if let mins = effectiveRecommendedMinutes {
                    Button { onApplySuggestion(mins) } label: {
                        Text(l10n.readinessApplySuggestion).font(.caption.weight(.semibold)).foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: colorScheme))
                            .padding(.horizontal, 13).padding(.vertical, 9)
                            .background(Capsule().fill(accentColor))
                            .contentShape(Capsule())
                    }.buttonStyle(SpringCapsuleStyle())
                }
                Button { onUseOriginal() } label: {
                    Text(l10n.readinessUseOriginal).font(.caption.weight(.semibold)).foregroundStyle(.primary)
                        .padding(.horizontal, 13).padding(.vertical, 9)
                        .background(Capsule().fill(Color.primary.opacity(0.10)))
                        .contentShape(Capsule())
                }.buttonStyle(SpringCapsuleStyle())
                Spacer(minLength: 0)
                Button { withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) { showManualPicker.toggle() } } label: {
                    Image(systemName: "slider.horizontal.3").font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.primary.opacity(0.10)))
                        .contentShape(Circle())
                }.buttonStyle(SpringCapsuleStyle(shape: Circle()))
            }
            if showManualPicker {
                HStack(spacing: 8) {
                    ForEach([ReadinessLevel.low, .moderate, .high], id: \.self) { level in
                        let selected = manualLevel == level
                        Button {
                            onManualSelect(level)
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) { showManualPicker = false }
                        } label: {
                            Text(l10n.readinessLevelLabel(level)).font(.caption.weight(.semibold))
                                .foregroundStyle(selected ? .white : .primary)
                                .padding(.horizontal, 10).padding(.vertical, 7)
                                .background(Capsule().fill(selected ? accentColor : Color.primary.opacity(0.10)))
                                .contentShape(Capsule())
                        }.buttonStyle(SpringCapsuleStyle())
                    }
                    if manualLevel != nil {
                        Button {
                            onManualSelect(nil)
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) { showManualPicker = false }
                        } label: {
                            Text(l10n.readinessAuto).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                .padding(.horizontal, 10).padding(.vertical, 7)
                                .background(Capsule().fill(Color.primary.opacity(0.08)))
                                .contentShape(Capsule())
                        }.buttonStyle(SpringCapsuleStyle())
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .top)))
            }
        }
        .padding(18)
        .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: AppRadius.card)
    }

    private var effectiveLevel: ReadinessLevel? { manualLevel ?? snapshot?.level }
    private var effectiveReason: String {
        if let m = manualLevel { return l10n.readinessManualReason(m) }
        return snapshot?.reason ?? l10n.readinessNoData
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

struct ContentView: View {
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    @AppStorage("zilvzhong.v7.glassAppearance") private var glassAppearanceRaw: String = GlassAppearance.osDefault.rawValue
    @AppStorage("zilvzhong.v7.language") private var languageRaw: String = AppLanguage.zhHans.rawValue
    @AppStorage("zilvzhong.v7.motto") private var customMotto: String = ""
    @AppStorage("zilvzhong.v7.focusMinutes") private var focusMinutes: Int = 25
    @AppStorage("zilvzhong.v7.soundEnabled") private var soundEnabled: Bool = false
    @AppStorage("zilvzhong.v7.soundID") private var selectedSoundID: Int = 1007
    @AppStorage("zilvzhong.v7.themeHex") private var themeHex: String = fallbackAccentHex
    @AppStorage("zilvzhong.v7.bgHex") private var bgHex: String = ""
    @AppStorage("zilvzhong.v7.bgImageBlur") private var bgImageBlur: Double = 0
    @AppStorage("zilvzhong.v7.savedBgImagesJSON") private var savedBgImagesJSON: String = "[]"
    @AppStorage("zilvzhong.v7.activeBgImageID") private var activeBgImageID: String = ""
    @AppStorage("zilvzhong.v7.recordsJSON") private var recordsJSON: String = "[]"
    @AppStorage("focusclock.tasks.v1") private var tasksJSON: String = "[]"
    @AppStorage("zilvzhong.v7.healthKitEnabled") private var healthKitEnabled: Bool = false
    @AppStorage("focusclock.health.permissionIntroSeen.v1") private var healthPermissionIntroSeen: Bool = false
    @State private var showHealthPermissionIntro: Bool = false
    @AppStorage("focusclock.mori.aiEndpoint.v1") private var moriAIEndpoint: String = ""
    @AppStorage("focusclock.mori.ai.chatConsentEndpoint.v1") private var moriAIConsentedEndpoint: String = ""
    @AppStorage("zilvzhong.v7.manualReadiness") private var manualReadinessRaw: String = ""
    @AppStorage("zilvzhong.v7.readinessSnapshotJSON") private var readinessSnapshotJSON: String = ""
    @AppStorage("focusclock.mori.individualState.v1") private var moriIndividualStateJSON: String = ""
    @AppStorage("focusclock.mori.quietMode.v1") private var moriQuietMode: Bool = false
    @AppStorage("focusclock.mori.autonomous.v1") private var moriAutonomousEnabled: Bool = true
    @AppStorage("focusclock.timer.hasStartedSession.v1") private var hasStartedSessionBefore: Bool = false
    @AppStorage("focusclock.timer.hasConfiguredInitialDuration.v1") private var hasConfiguredInitialDuration: Bool = false

    @StateObject private var healthKit = HealthKitService()

    @State private var didLoadData: Bool = false
    @State private var selectedTab: DockTab = .timer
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
    @State private var confirmEndInline: Bool = false
    @State private var confirmEndTask: Task<Void, Never>?
    @State private var confirmDeleteBgTask: Task<Void, Never>?
    @State private var photoLoadTask: Task<Void, Never>?
    @State private var showDurationWheel: Bool = false
    @State private var wheelHours: Int = 0
    @State private var wheelMinutes: Int = 25
    @State private var isDraggingWheel: Bool = false
    @State private var records: [SessionRecord] = []
    @State private var tasks: [FocusTask] = []
    @State private var selectedTaskID: UUID? = nil
    @State private var activeSessionTaskID: UUID? = nil
    private enum StatsRange: String, CaseIterable, Identifiable {
        case day, week, month
        var id: String { rawValue }
    }
    private enum TimelineRoute: Hashable {
        case readiness
        case day(Date)
    }
    @State private var statsRange: StatsRange = .day
    @State private var statsAnchorDate: Date = Date()
    @State private var selectedStatsDetailDate: Date? = nil
    @State private var dayPieShowsNames: Bool = false
    @State private var timelinePath: [TimelineRoute] = []
    @State private var activeSwipedKey: String? = nil
    @State private var confirmDeleteBgID: String? = nil
    @State private var mottoDraft: String = ""
    @State private var mottoJustSaved: Bool = false
    @State private var mottoResetTask: Task<Void, Never>?
    @FocusState private var mottoFocused: Bool
    @State private var customThemeColor: Color = Color(hex: fallbackAccentHex) ?? .blue
    @State private var customBgColor: Color = Color(hex: "#0E2B52") ?? .blue
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var savedBgImages: [SavedBgImageItem] = []
    @State private var hapticMediumTrigger: Int = 0
    @State private var hapticSuccessTrigger: Int = 0
    @State private var hapticWarningTrigger: Int = 0
    @State private var readinessSnapshot: ReadinessSnapshot? = nil
    @State private var moriIndividualState = MoriIndividualState()
    @State private var moriTouchUntil: Date = .distantPast
    @State private var moriClockTick: Int = 0
    @State private var showMoriSpace: Bool = false
    @State private var moriSpaceContentVisible: Bool = false
    @State private var moriConversation: [MoriChatMessage] = []
    @State private var moriChatPhase: MoriChatPhase = .idle
    @State private var moriChatError: String? = nil
    @State private var activeChatRequestID: UUID? = nil
    @State private var activeChatTask: Task<Void, Never>? = nil
    @State private var moriSourceFrame: CGRect = .zero
    @State private var moriTargetFrame: CGRect = .zero
    @State private var moriWaveIsActive: Bool = false
    @State private var moriParticleExpansion: CGFloat = 0
    @State private var moriParticleOpacity: Double = 1
    @State private var moriTransitionTask: Task<Void, Never>?

#if canImport(UIKit)
    @State private var bgImageCache: [String: UIImage] = [:]
    @State private var bgImageIsDark: [String: Bool] = [:]
#endif

    @Namespace private var modePillNamespace
    @Namespace private var actionMorphNamespace
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let headerContentClearance: CGFloat = 68

    private var appLanguage: AppLanguage { AppLanguage(rawValue: languageRaw) ?? .zhHans }
    private var l10n: L10n { L10n(lang: appLanguage) }
    private var resolvedMoriAIEndpoint: String {
        let configured = moriAIEndpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        return configured.isEmpty ? "https://zhixu-mori-ai.zhixu-mori.workers.dev" : configured
    }
    private var glassAppearance: GlassAppearance {
        guard GlassAppearance.supportsLiquidGlass else { return .frosted }
        return GlassAppearance(rawValue: glassAppearanceRaw) ?? .liquidGlass
    }
    private var useLiquidGlass: Bool { glassAppearance.usesLiquidGlass }
    private var hasActiveBgImage: Bool {
#if canImport(UIKit)
        return !activeBgImageID.isEmpty && bgImageCache[activeBgImageID] != nil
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
        if hasActiveBgImage, let isDark = bgImageIsDark[activeBgImageID] { return isDark }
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
    private var todayTotalSeconds: Int { todayRecords.reduce(0) { $0 + $1.durationSeconds } }
    private var lifetimeTotalSeconds: Int { records.reduce(0) { $0 + $1.durationSeconds } }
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
        records(on: date).reduce(0) { $0 + $1.durationSeconds }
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
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                statsAnchorDate = next
                selectedStatsDetailDate = nil
                timelinePath.removeAll()
            }
        }
    }
    private func openStatsDayDetail(_ date: Date) {
        selectedStatsDetailDate = date
        timelinePath.append(.day(date))
    }

    private var monthlyHourlyBins: [(hour: Int, minutes: Int)] {
        let cal = Calendar.current
        let monthRecs = records.filter { cal.isDate($0.completedAt, equalTo: statsAnchorDate, toGranularity: .month) }
        var buckets = Array(repeating: 0, count: 12) // 0, 2, 4, ..., 22
        for rec in monthRecs {
            let h = cal.component(.hour, from: rec.completedAt)
            buckets[min(11, max(0, h / 2))] += rec.durationSeconds
        }
        return buckets.enumerated().map { (hour: $0.offset * 2, minutes: Int(round(Double($0.element) / 60.0))) }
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
        switch MoriBehaviorEngine.energyBand(for: moriIndividualState) {
        case .low: return .low
        case .balanced: return .moderate
        case .high: return .high
        }
    }

    private var moriUserSignals: MoriUserSignals {
        let recent = records.filter { $0.completedAt >= Date().addingTimeInterval(-7 * 24 * 60 * 60) }
        let recentTen = records.sorted { $0.completedAt > $1.completedAt }.prefix(10)
        let interruptionRate = recentTen.isEmpty ? nil : Double(recentTen.filter { $0.wasInterrupted == true }.count) / Double(recentTen.count)
        let focusPhase: MoriUserSignals.FocusPhase = isRunning ? .focusing : (isPaused ? .paused : .inactive)
        let currentTaskID = activeSessionTaskID ?? selectedTaskID
        let currentTask = currentTaskID.flatMap { id in tasks.first { $0.id == id } }
        let readiness: MoriUserSignals.MoriReadiness? = {
            let healthDerivedLevel = healthKitEnabled && healthKit.hasReadableData ? readinessSnapshot?.level : nil
            let level = manualReadiness ?? healthDerivedLevel
            guard let level else { return nil }
            let healthCoverage = healthKitEnabled && healthKit.hasReadableData ? (healthKit.latestSignals.map { signals in
                (signals.sleepRatio == nil ? 0.0 : 0.45)
                + (signals.rhrDelta == nil ? 0.0 : 0.25)
                + (signals.hrvRatio == nil ? 0.0 : 0.15)
                + (signals.yesterdayLoad == nil ? 0.0 : 0.15)
            } ?? 0) : 0
            let confidence = manualReadiness != nil ? 0.35 : (healthCoverage > 0 ? healthCoverage : 0.55)
            let mapped: MoriUserSignals.MoriReadiness.Level
            switch level {
            case .low: mapped = .low
            case .moderate: mapped = .moderate
            case .high: mapped = .high
            }
            return .init(level: mapped, confidence: confidence, source: manualReadiness != nil ? "manual" : "saved-readiness")
        }()
        return MoriUserSignals(
            focusPhase: focusPhase,
            recentFocusMinutes: recent.isEmpty ? nil : Double(recent.reduce(0) { $0 + $1.durationSeconds }) / 60.0,
            recentInterruptionRate: interruptionRate,
            currentTaskCategory: currentTask?.category,
            currentTaskLoad: currentTask?.cognitiveLoad.rawValue,
            plannedFocusMinutes: mode == .countdown ? Double(currentTask?.estimatedMinutes ?? max(1, totalSessionSeconds / 60)) : nil,
            readiness: readiness
        )
    }

    private var moriBehaviorFrame: MoriBehaviorFrame {
        _ = moriClockTick
        return MoriBehaviorEngine.makeFrame(
            user: moriUserSignals,
            individual: moriIndividualState,
            context: MoriBehaviorContext(
                isAppVisible: scenePhase == .active,
                isFocusActive: isRunning && !isBreakMode,
                isBreakActive: isBreakMode,
                isQuietModeEnabled: moriQuietMode,
                allowsProactiveBehavior: moriAutonomousEnabled,
                reduceMotion: accessibilityReduceMotion,
                userDidInteract: Date() < moriTouchUntil
            )
        )
    }

    private func applyMoriEvent(_ event: MoriBehaviorEvent) {
        moriIndividualState = MoriBehaviorEngine.applying(event, to: moriIndividualState)
        persistMoriState()
    }

    private func persistMoriState() {
        guard let data = try? JSONEncoder().encode(moriIndividualState),
              let json = String(data: data, encoding: .utf8) else { return }
        moriIndividualStateJSON = json
    }

    private func recordMoriAction(_ action: MoriAction) {
        let updated = MoriBehaviorEngine.recording(action, in: moriIndividualState)
        guard updated != moriIndividualState else { return }
        moriIndividualState = updated
        persistMoriState()
    }

    private func interactWithMori() {
        applyMoriEvent(.userInteraction)
        moriTouchUntil = Date().addingTimeInterval(1.4)
    }

    private func submitMoriConversation() {
        guard moriChatPhase != .thinking, moriConversation.last?.role == "user" else { return }
        activeChatTask?.cancel()
        let requestID = UUID()
        activeChatRequestID = requestID
        moriChatError = nil
        moriChatPhase = .thinking
        let requestMessages = moriConversation
        let endpoint = moriAIEndpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "https://zhixu-mori-ai.zhixu-mori.workers.dev"
            : moriAIEndpoint

        activeChatTask = Task { @MainActor in
            do {
                let response = try await MoriAIService.reply(endpoint: endpoint, messages: requestMessages)
                guard activeChatRequestID == requestID else { return }
                moriConversation.append(MoriChatMessage(role: "assistant", content: response))
                moriChatPhase = .responding
                try? await Task.sleep(nanoseconds: 420_000_000)
                guard activeChatRequestID == requestID else { return }
                moriChatPhase = .idle
                activeChatRequestID = nil
                activeChatTask = nil
            } catch is CancellationError {
                guard activeChatRequestID == requestID else { return }
                moriChatPhase = .cancelled
                activeChatRequestID = nil
                activeChatTask = nil
            } catch {
                guard activeChatRequestID == requestID else { return }
                moriChatError = error.localizedDescription
                moriChatPhase = .failed
                activeChatRequestID = nil
                activeChatTask = nil
            }
        }
    }

    private func cancelMoriConversation() {
        guard moriChatPhase == .thinking else { return }
        let task = activeChatTask
        activeChatRequestID = nil
        activeChatTask = nil
        moriChatPhase = .cancelled
        task?.cancel()
    }

    private var moriDetailSpaceView: some View {
        MoriDetailSpaceView(
            action: moriBehaviorFrame.action,
            accentColor: accentColor,
            l10n: l10n,
            recentFocusMinutes: moriUserSignals.recentFocusMinutes ?? 0,
            motionIntensity: moriBehaviorFrame.motionIntensity,
            isActive: scenePhase == .active,
            isFocusActive: isRunning && !isBreakMode,
            sessionCount: records.filter { $0.completedAt >= Date().addingTimeInterval(-7 * 24 * 60 * 60) }.count,
            healthSignals: healthKitEnabled ? healthKit.latestSignals : nil,
            healthAccessRequested: healthKitEnabled && healthKit.hasRequestedAuthorization,
            onRequestHealthAccess: {
                if healthKit.hasRequestedAuthorization {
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
                healthKitEnabled = false
                healthKit.clear()
                readinessSnapshot = nil
                readinessSnapshotJSON = ""
            },
            aiEndpoint: resolvedMoriAIEndpoint,
            useLiquidGlass: useLiquidGlass,
            colorScheme: effectiveColorScheme,
            conversation: $moriConversation,
            chatPhase: moriChatPhase,
            energyBand: MoriBehaviorEngine.energyBand(for: moriIndividualState),
            chatError: moriChatError,
            onInteract: { _ in interactWithMori() },
            onSendMessage: { _ in interactWithMori() },
            onSubmitConversation: { submitMoriConversation() },
            onCancelConversation: { cancelMoriConversation() },
            onClose: { closeMoriSpace() }
        )
        .overlay(alignment: .leading) {
            Color.clear
                .frame(width: 28)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 26, coordinateSpace: .local)
                        .onEnded { value in
                            let dx = value.translation.width
                            let dy = value.translation.height
                            guard dx > 72, dx > abs(dy) * 1.35 else { return }
                            closeMoriSpace()
                        }
                )
                .allowsHitTesting(showMoriSpace && moriSpaceContentVisible)
        }
    }

    /// The destination is measured while invisible, so the particle field can
    /// bloom and re-form around the exact same 112pt orb before the handoff.
    private func openMoriSpace() {
        moriTransitionTask?.cancel()
        moriSpaceContentVisible = false
        moriParticleExpansion = 0
        moriParticleOpacity = 1

        if accessibilityReduceMotion {
            moriWaveIsActive = false
            showMoriSpace = true
            moriSpaceContentVisible = true
            return
        }

        showMoriSpace = true
        moriWaveIsActive = true
        moriTransitionTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 70_000_000)
            guard !Task.isCancelled, showMoriSpace else { return }
            withAnimation(.timingCurve(0.18, 0.82, 0.22, 1.0, duration: 0.92)) {
                moriParticleExpansion = 1
            }
            try? await Task.sleep(nanoseconds: 920_000_000)
            guard !Task.isCancelled, showMoriSpace else { return }
            withAnimation(.easeInOut(duration: 0.26)) {
                moriSpaceContentVisible = true
                moriParticleOpacity = 0
            }
            try? await Task.sleep(nanoseconds: 270_000_000)
            guard !Task.isCancelled, showMoriSpace else { return }
            moriWaveIsActive = false
            moriParticleExpansion = 0
            moriParticleOpacity = 1
        }
    }

    private func closeMoriSpace() {
        moriTransitionTask?.cancel()
        withAnimation(.easeIn(duration: 0.18)) {
            moriSpaceContentVisible = false
        }
        if accessibilityReduceMotion {
            moriWaveIsActive = false
            moriParticleExpansion = 0
            moriParticleOpacity = 1
            showMoriSpace = false
            return
        }

        moriParticleOpacity = 1
        moriParticleExpansion = 1
        moriWaveIsActive = true
        moriTransitionTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 190_000_000)
            guard !Task.isCancelled else { return }
            showMoriSpace = false
            try? await Task.sleep(nanoseconds: 40_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.86)) {
                moriParticleExpansion = 0
            }
            try? await Task.sleep(nanoseconds: 860_000_000)
            guard !Task.isCancelled, !showMoriSpace else { return }
            moriWaveIsActive = false
            moriParticleExpansion = 0
            moriParticleOpacity = 1
        }
    }

    var body: some View {
        GeometryReader { transitionGeometry in
            ZStack {
            mainContent
            .opacity(showMoriSpace && moriSpaceContentVisible ? 0 : 1)
            .allowsHitTesting(!showMoriSpace)
            .preferredColorScheme(effectivePreferredColorScheme)
            .tint(accentColor)
            .environment(\.locale, currentLocale)
            .compatHapticSelection(selectedTab)
            .compatHapticSelection(mode)
            .compatHapticSelection(languageRaw)
            .compatHapticSelection(glassAppearanceRaw)
            .modifier(ActionHapticsModifier(mediumTrigger: hapticMediumTrigger, successTrigger: hapticSuccessTrigger, warningTrigger: hapticWarningTrigger))
            .onChange(of: tasks) { _, _ in
                syncSelectedTaskAfterTaskMutation()
                syncHomeWidget()
                saveTasks()
            }
            .onChange(of: selectedTab) { _, _ in
            activeSwipedKey = nil; confirmDeleteBgID = nil; confirmDeleteBgTask?.cancel()
            showDurationWheel = false; isDraggingWheel = false
            timelinePath.removeAll()
            }
            .onChange(of: statsRange) { _, _ in
            selectedStatsDetailDate = nil
            timelinePath.removeAll()
            }
            .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
            loadDataIfNeeded()
            handleWidgetCommand()
            syncTimerWithClock()
            syncHomeWidget()
            if healthKitEnabled && healthKit.hasRequestedAuthorization {
                Task { await healthKit.refresh() }
            }
            }
            }
            .onDisappear { confirmEndTask?.cancel(); confirmDeleteBgTask?.cancel(); mottoResetTask?.cancel(); photoLoadTask?.cancel(); moriTransitionTask?.cancel() }
            .onChange(of: selectedPhotoItem) { _, newItem in handlePhotoSelection(newItem) }
            .onChange(of: healthKit.snapshot) { _, snap in
            if let snap = snap {
            readinessSnapshot = snap
            persistReadinessSnapshot(snap)
            if let readiness = moriUserSignals.readiness,
            readiness.normalizedConfidence >= 0.65 {
            applyMoriEvent(.readinessChanged(readiness.level))
            }
            }
            }
            .onChange(of: moriBehaviorFrame.action) { _, action in recordMoriAction(action) }
            .onAppear {
            if moriAIEndpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                moriAIEndpoint = "https://zhixu-mori-ai.zhixu-mori.workers.dev"
            }
            loadDataIfNeeded()
            handleWidgetCommand()
            syncHomeWidget()
            }
            .alert(
                Text(l10n.healthPermissionIntroTitle),
                isPresented: $showHealthPermissionIntro
            ) {
                Button(l10n.healthPermissionIntroContinue) {
                    healthPermissionIntroSeen = true
                    healthKitEnabled = true
                    Task {
                        if await healthKit.requestAuthorization() {
                            await healthKit.refresh()
                        }
                    }
                }
                Button(l10n.healthPermissionIntroLater, role: .cancel) {
                    healthPermissionIntroSeen = true
                }
            } message: {
                Text(l10n.healthPermissionIntroMessage)
            }
            .onReceive(ticker) { _ in
            handleWidgetCommand()
            if scenePhase == .active && (selectedTab == .timer || selectedTab == .readiness || selectedTab == .timeline) {
            moriClockTick = (moriClockTick + 1) % 10_000
            }
            handleTick()
            }
            .task {
            if healthKitEnabled && healthKit.isAvailable && healthKit.hasRequestedAuthorization {
                await healthKit.refresh()
            }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 26, coordinateSpace: .local)
                    .onEnded { value in
                        guard !showMoriSpace, !moriWaveIsActive, !isDraggingWheel,
                              activeSwipedKey == nil, selectedTab != .readiness,
                              selectedTab != .tasks, selectedTab != .timeline,
                              timelinePath.isEmpty else { return }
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
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                            selectedTab = tabs[nextIndex]
                        }
                    },
                including: timelinePath.isEmpty ? .all : .none
            )
                if moriWaveIsActive {
                    let fullWidth = transitionGeometry.size.width + transitionGeometry.safeAreaInsets.leading + transitionGeometry.safeAreaInsets.trailing
                    let fullHeight = transitionGeometry.size.height + transitionGeometry.safeAreaInsets.top + transitionGeometry.safeAreaInsets.bottom
                    let sourceFrame = moriSourceFrame == .zero
                        ? CGRect(x: fullWidth * 0.5 - 75, y: fullHeight * 0.5 - 67, width: 150, height: 134)
                        : moriSourceFrame.offsetBy(dx: transitionGeometry.safeAreaInsets.leading, dy: transitionGeometry.safeAreaInsets.top)
                    let destinationFrame = moriTargetFrame == .zero
                        ? CGRect(x: fullWidth * 0.5 - 56, y: fullHeight * 0.20 - 56, width: 112, height: 112)
                        : moriTargetFrame.offsetBy(dx: transitionGeometry.safeAreaInsets.leading, dy: transitionGeometry.safeAreaInsets.top)
                    let sourceAnchor = CGPoint(
                        x: min(1, max(0, sourceFrame.midX / max(1, fullWidth))),
                        y: min(1, max(0, sourceFrame.midY / max(1, fullHeight)))
                    )
                    let destinationAnchor = CGPoint(
                        x: min(1, max(0, destinationFrame.midX / max(1, fullWidth))),
                        y: min(1, max(0, destinationFrame.midY / max(1, fullHeight)))
                    )
                    let sourceScale = Double(sourceFrame.height * (112.0 / 134.0) / max(1, fullHeight))
                    let destinationScale = Double(destinationFrame.height / max(1, fullHeight))
                    ZStack {
                        Color(uiColor: .systemBackground)
                            .opacity(moriParticleExpansion)
                        MoriParticleView(
                            action: moriBehaviorFrame.action,
                            chatPhase: moriChatPhase,
                            energyBand: MoriBehaviorEngine.energyBand(for: moriIndividualState),
                            motionIntensity: moriBehaviorFrame.motionIntensity,
                            isActive: scenePhase == .active,
                            isFocusActive: isRunning && !isBreakMode,
                            prefersReducedCadence: false,
                            expansion: Double(moriParticleExpansion),
                            expansionAnchor: sourceAnchor,
                            expansionTarget: destinationAnchor,
                            expansionBaseScale: sourceScale,
                            expansionTargetScale: destinationScale
                        )
                        .opacity(moriParticleOpacity)
                        .allowsHitTesting(false)
                    }
                    .frame(width: fullWidth, height: fullHeight)
                    .offset(x: -transitionGeometry.safeAreaInsets.leading, y: -transitionGeometry.safeAreaInsets.top)
                    .ignoresSafeArea()
                    .zIndex(100)
                    .accessibilityHidden(true)
                }
                if showMoriSpace {
                    moriDetailSpaceView
                        .opacity(moriSpaceContentVisible ? 1 : 0)
                        .allowsHitTesting(moriSpaceContentVisible)
                        .transition(.opacity)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .padding(.top, transitionGeometry.safeAreaInsets.top)
                        .background(Color(uiColor: .systemBackground).ignoresSafeArea())
                        .frame(
                            width: transitionGeometry.size.width + transitionGeometry.safeAreaInsets.leading + transitionGeometry.safeAreaInsets.trailing,
                            // Keep the keyboard's bottom safe area out of this fixed
                            // fullscreen overlay so the inset composer can rise with it.
                            height: transitionGeometry.size.height + transitionGeometry.safeAreaInsets.top
                        )
                        .offset(x: -transitionGeometry.safeAreaInsets.leading, y: -transitionGeometry.safeAreaInsets.top)
                        // Keep the bottom keyboard safe area active so the chat composer
                        // and its scroll viewport move with the software keyboard.
                        .ignoresSafeArea(.container, edges: [.top, .horizontal])
                        .zIndex(101)
                }
            }
        }
        .coordinateSpace(name: "focusclock-mori-wave")
        .onPreferenceChange(MoriSourceFramePreferenceKey.self) { frame in
            if frame != .zero { moriSourceFrame = frame }
        }
        .onPreferenceChange(MoriHeroFramePreferenceKey.self) { frame in
            if frame != .zero { moriTargetFrame = frame }
        }
    }

    private var mainContent: some View {
        GeometryReader { outerGeo in
            let profile = DeviceLayoutProfile.resolve(width: outerGeo.size.width, height: outerGeo.size.height, hSize: horizontalSizeClass)
            ZStack(alignment: .bottom) {
                backgroundLayer.ignoresSafeArea().allowsHitTesting(false)
                ZStack(alignment: .top) {
                    activeTabContent(profile: profile)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if !(selectedTab == .timeline && !timelinePath.isEmpty) {
                        headerBar.padding(.horizontal, profile.horizontalMargin).padding(.top, 10).padding(.bottom, 16).background(topEdgeProgressiveBlur)
                    }
                }
                if !(selectedTab == .timeline && !timelinePath.isEmpty) {
                    bottomDock(profile: profile).id(useLiquidGlass)
                }
            }
        }
    }

    private func activeTabContent(profile: DeviceLayoutProfile) -> some View {
        let content: AnyView

        switch selectedTab {
        case .timer:
            content = AnyView(timerTabView(profile: profile))
        case .tasks:
            content = AnyView(
                TaskBoardView(
                    tasks: $tasks,
                    l10n: l10n,
                    accentColor: accentColor,
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: effectiveColorScheme,
                    onSelect: { task in
                        guard !isRunning && !isPaused else { return }
                        selectedTaskID = task.id
                        mode = task.mode
                        focusMinutes = task.estimatedMinutes
                        wheelHours = task.estimatedMinutes / 60
                        wheelMinutes = task.estimatedMinutes % 60
                        totalSessionSeconds = task.estimatedMinutes * 60
                        remainingSeconds = totalSessionSeconds
                        elapsedSeconds = 0
                        syncHomeWidget()
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                            selectedTab = .timer
                        }
                    },
                    activeSwipedKey: $activeSwipedKey
                )
                .padding(.top, headerContentClearance + 8)
                .padding(.bottom, useLiquidGlass ? 110 : 86)
            )
        case .readiness:
            content = AnyView(readinessTabView(profile: profile))
        case .timeline:
            content = AnyView(timelineTabView(profile: profile))
        case .settings:
            content = AnyView(settingsTabView(profile: profile))
        }

        return content
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.22), value: selectedTab)
    }

    private func handlePhotoSelection(_ newItem: PhotosPickerItem?) {
        photoLoadTask?.cancel()
        guard let newItem else { return }
        photoLoadTask = Task {
            defer { selectedPhotoItem = nil }
            guard let data = try? await newItem.loadTransferable(type: Data.self), !Task.isCancelled else { return }
#if canImport(UIKit)
            guard let uiImage = UIImage(data: data), let saved = BackgroundGalleryStore.save(uiImage) else { return }
            let isDark = uiImage.isDarkImage()
            await MainActor.run {
                guard !Task.isCancelled else { return }
                if savedBgImages.count >= maxSavedBgImages {
                    let removed = savedBgImages.removeFirst()
                    bgImageCache.removeValue(forKey: removed.id); bgImageIsDark.removeValue(forKey: removed.id)
                    BackgroundGalleryStore.delete(removed.filename)
                }
                savedBgImages.append(saved); bgImageCache[saved.id] = uiImage; bgImageIsDark[saved.id] = isDark
                activeBgImageID = saved.id; saveBgGallery(); hapticSuccessTrigger += 1
            }
#endif
        }
    }

    private var topEdgeProgressiveBlur: some View {
        Rectangle().fill(.ultraThinMaterial)
            .overlay((effectiveColorScheme == .dark ? Color.black : Color.white).opacity(0.22))
            .mask(LinearGradient(stops: [.init(color: .black, location: 0.0), .init(color: .black, location: 0.56), .init(color: .black.opacity(0.55), location: 0.78), .init(color: .clear, location: 1.0)], startPoint: .top, endPoint: .bottom))
            .ignoresSafeArea(edges: .top).allowsHitTesting(false)
    }

    private var backgroundLayer: some View {
        ZStack {
#if canImport(UIKit)
            if let img = bgImageCache[activeBgImageID], !activeBgImageID.isEmpty {
                GeometryReader { geo in
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .blur(radius: bgImageBlur).scaleEffect(bgImageBlur > 0 ? 1.06 : 1.0).clipped()
                }
            } else { solidGradientBackground }
#else
            solidGradientBackground
#endif
        }.animation(.easeInOut(duration: 0.4), value: accentColor)
    }

    private var solidGradientBackground: some View {
        ZStack {
            if let custom = Color(hex: bgHex), !bgHex.isEmpty { custom }
            else { effectiveColorScheme == .dark ? Color.black : Color.white }
            RadialGradient(colors: [accentColor.opacity(effectiveColorScheme == .dark ? 0.16 : 0.08), Color.clear], center: .top, startRadius: 20, endRadius: 520)
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            if selectedTab == .readiness {
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                        selectedTab = .timeline
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 44, height: 44)
                        .adaptiveRoundedSurface(
                            useLiquidGlass: useLiquidGlass,
                            colorScheme: effectiveColorScheme,
                            cornerRadius: 22,
                            interactive: true
                        )
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(l10n.secondaryBackLabel)
            }
            Text(selectedTab == .timer ? homeHeaderTitle : l10n.tabTitle(selectedTab))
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
    private var modeSwitcher: some View {
        Group {
            if useLiquidGlass {
                Picker("", selection: Binding(get: { mode }, set: { newMode in switchMode(to: newMode) })) {
                    ForEach(ClockMode.allCases) { item in Text(l10n.modeLabel(item)).tag(item) }
                }.pickerStyle(.segmented).frame(width: 248).id(modeSwitcherID)
            } else {
                HStack(spacing: 0) {
                    ForEach(ClockMode.allCases) { item in
                        let selected = mode == item
                        Button { switchMode(to: item) } label: {
                            Text(l10n.modeLabel(item)).font(.system(size: 13, weight: selected ? .semibold : .medium))
                                .foregroundStyle(selected ? Color.primary : Color.secondary)
                                .lineLimit(1).minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background {
                                    if selected {
                                        Capsule().fill(effectiveColorScheme == .dark ? Color.white.opacity(0.24) : Color.white)
                                            .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                                            .matchedGeometryEffect(id: "frostedModeThumb", in: modePillNamespace)
                                    }
                                }
                                .contentShape(Capsule())
                        }.buttonStyle(SpringCapsuleStyle(pressedScale: 0.97))
                    }
                }
                .padding(2.5).frame(width: 248, height: 32)
                .background(Capsule().fill(Color.primary.opacity(effectiveColorScheme == .dark ? 0.18 : 0.10)))
                .id("modeFrosted")
            }
        }
        .disabled(isRunning || isPaused)
        .opacity((isRunning || isPaused) ? 0.78 : 1.0)
    }

    private func timerTabView(profile: DeviceLayoutProfile) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                HStack {
                    Spacer()
                }
                modeSwitcher.padding(.top, 6)

                ringDialSection(profile: profile)

                if showDurationWheel && mode == .countdown && !isRunning && !isPaused {
                    InlineDurationWheelCard(
                        hours: $wheelHours, minutes: $wheelMinutes, isDraggingWheel: $isDraggingWheel,
                        useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, accentColor: accentColor, l10n: l10n,
                        onLiveChange: { newTotalMins in
                            hasConfiguredInitialDuration = true
                            let clamped = min(720, max(1, newTotalMins))
                            if newTotalMins > 720 { wheelHours = 12; wheelMinutes = 0 }
                            else if newTotalMins < 1 { wheelHours = 0; wheelMinutes = 1 }
                            totalSessionSeconds = clamped * 60; remainingSeconds = clamped * 60; focusMinutes = clamped
                            if let selectedTaskID,
                               let taskIndex = tasks.firstIndex(where: { $0.id == selectedTaskID }) {
                                tasks[taskIndex].estimatedMinutes = clamped
                                saveTasks()
                            }
                            syncHomeWidget()
                        },
                        onDone: { hasConfiguredInitialDuration = true; isDraggingWheel = false; withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { showDurationWheel = false } }
                    )
                    .frame(maxWidth: profile.timerControlMaxWidth)
                    .transition(.asymmetric(insertion: .scale(scale: 0.90, anchor: .center).combined(with: .opacity), removal: .scale(scale: 0.92, anchor: .center).combined(with: .opacity)))
                }

                actionButtons.frame(maxWidth: profile.timerControlMaxWidth)


            }
            .padding(.top, headerContentClearance + 8)
            .padding(.horizontal, profile.horizontalMargin)
            .padding(.bottom, useLiquidGlass ? 110 : 86)
            .frame(maxWidth: .infinity)
        }
        .scrollDisabled(isDraggingWheel)
        .scrollBounceBehavior(.basedOnSize)
        .animation(.easeInOut(duration: 0.4), value: accentColor)
    }

    private func ringDialSection(profile: DeviceLayoutProfile) -> some View {
        GeometryReader { geo in
            let candidate = min(geo.size.width * 0.74, geo.size.height - 12)
            let size = min(max(candidate, profile.dialMinSize), profile.dialMaxSize)
            ZStack {
                Circle().fill(.ultraThinMaterial)
                    .overlay(Circle().fill((effectiveColorScheme == .dark ? Color.black : Color.white).opacity(0.32)))
                Circle().stroke(accentColor.opacity(0.18), lineWidth: 14)
                Circle().trim(from: 0, to: max(0, min(1, ringProgress)))
                    .stroke(accentColor, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.35), value: ringProgress)
                VStack(spacing: 8) {
                    Text(statusSubtitle).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                    if shouldShowFirstSessionPrompt {
                        VStack(spacing: 7) {
                            Text(l10n.firstSessionPromptTitle)
                                .font(.system(size: 19, weight: .semibold, design: .rounded))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(l10n.firstSessionPromptHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 22)
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    } else {
                        StandByClockDigits(text: formatClock(displayedSeconds), countsDown: mode == .countdown, isDraggingWheel: isDraggingWheel)
                            .padding(.horizontal, 18)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .animation(.spring(response: 0.42, dampingFraction: 0.82), value: shouldShowFirstSessionPrompt)
            }
            .frame(width: size, height: size).frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Circle())
            .onTapGesture {
                guard mode == .countdown, !isRunning, !isPaused, !isBreakMode else { return }
                let baseMins = max(1, totalSessionSeconds / 60)
                wheelHours = baseMins / 60; wheelMinutes = baseMins % 60
                withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { showDurationWheel.toggle() }
            }
        }
        .frame(height: profile.dialMaxSize + 12)
    }

    private var statusSubtitle: String {
        if isBreakMode { return l10n.resting }
        if isPaused { return l10n.paused }
        if isRunning { return l10n.focusing }
        return l10n.readyFocus
    }

    private var actionButtons: some View {
        GeometryReader { geo in
            let settledSpacing: CGFloat = 14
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
                        HStack(spacing: 6) {
                            Image(systemName: confirmEndInline ? "checkmark" : "stop.fill")
                            Text(confirmEndInline ? l10n.confirmEnd : l10n.end).fontWeight(.semibold).lineLimit(1)
                        }
                        .foregroundStyle(secondaryFg).opacity(secondaryAlpha)
                        .frame(width: halfWidth, height: 54)
                        .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, tint: secondaryTint, interactive: true)
                        .clipShape(Capsule()).contentShape(Capsule())
                    }
                    .buttonStyle(SpringCapsuleStyle())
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
                    HStack(spacing: primaryIconSpacing) {
                        Image(systemName: primaryActionIcon).font(.system(size: 14, weight: .semibold))
                        Text(primaryActionTitle).font(.system(size: 16, weight: .semibold, design: .rounded)).lineLimit(1)
                    }
                    .foregroundStyle(focusSurfaceForeground(for: accentColor, useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme))
                    .frame(width: primaryWidth, height: 54)
                    .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, tint: accentColor, interactive: true)
                    .clipShape(Capsule()).contentShape(Capsule())
                }
                .buttonStyle(SpringCapsuleStyle())
                .adaptiveGlassID("primaryAction", in: actionMorphNamespace, useLiquidGlass: useLiquidGlass)
                .zIndex(2)
            }
        }
        .adaptiveGlassContainer(useLiquidGlass: useLiquidGlass, spacing: 14)
        .frame(height: 54)
    }

    private func handleEndButtonTap() {
        if confirmEndInline {
            confirmEndTask?.cancel()
            finishSession(completedNaturally: false)
        } else {
            hapticWarningTrigger += 1
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) { confirmEndInline = true }
            confirmEndTask?.cancel()
            confirmEndTask = Task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.80)) { confirmEndInline = false }
                }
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
                .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                ReadinessCard(
                    snapshot: healthKitEnabled && healthKit.hasReadableData ? readinessSnapshot : nil,
                    manualLevel: manualReadiness,
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: effectiveColorScheme,
                    accentColor: accentColor,
                    l10n: l10n,
                    onApplySuggestion: { mins in
                        hasConfiguredInitialDuration = true
                        isBreakMode = false
                        mode = .countdown
                        totalSessionSeconds = mins * 60
                        remainingSeconds = mins * 60
                        wheelHours = mins / 60
                        wheelMinutes = mins % 60
                        focusMinutes = mins
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                            selectedTab = .timer
                        }
                        startSession()
                    },
                    onUseOriginal: {
                        manualReadinessRaw = ""
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                            selectedTab = .timer
                        }
                    },
                    onManualSelect: { level in
                        manualReadinessRaw = level?.rawValue ?? ""
                        hapticMediumTrigger += 1
                    }
                )

                taskInsightsCard(records: records)
            }
            .padding(.top, isPushed ? 16 : headerContentClearance + 8)
            .padding(.horizontal, profile.horizontalMargin)
            .padding(.bottom, isPushed ? 28 : (useLiquidGlass ? 110 : 86))
            .frame(maxWidth: profile.contentMaxWidth).frame(maxWidth: .infinity)
        }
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
        let summaries = tasks.compactMap { task -> TaskFocusSummary? in
            let matching = source.filter { $0.taskID == task.id }
            guard !matching.isEmpty else { return nil }
            return TaskFocusSummary(
                task: task,
                totalSeconds: matching.reduce(0) { $0 + $1.durationSeconds },
                sessionCount: matching.count
            )
        }.sorted { $0.totalSeconds > $1.totalSeconds }
        let unassignedCount = source.filter { $0.taskID == nil }.count

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Text(l10n.taskInsightsTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Image(systemName: "checklist")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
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
                            .fill(summary.task.priority == .high ? Color.orange : (summary.task.priority == .low ? Color.secondary : accentColor))
                            .frame(width: 7, height: 7)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(summary.task.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text(l10n.taskSessionCount(summary.sessionCount))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        Text(l10n.formatShortDuration(summary.totalSeconds))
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
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)
    }

    private func insightsBuddyEntryCard() -> some View {
        FocusBuddyView(
            l10n: l10n,
            action: moriBehaviorFrame.action,
            motionIntensity: moriBehaviorFrame.motionIntensity,
            isActive: scenePhase == .active && selectedTab == .timeline && !showMoriSpace && !moriWaveIsActive,
            isFocusActive: isRunning && !isBreakMode,
            prefersReducedCadence: true,
            onInteract: { _ in
                interactWithMori()
                openMoriSpace()
            }
        )
        .frame(width: 150, height: 134)
        .background(GeometryReader { proxy in
            Color.clear.preference(
                key: MoriSourceFramePreferenceKey.self,
                value: proxy.frame(in: .named("focusclock-mori-wave"))
            )
        })
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .opacity(showMoriSpace || moriWaveIsActive ? 0 : 1)
        .animation(.easeOut(duration: 0.2), value: showMoriSpace || moriWaveIsActive)
        .accessibilityLabel(l10n.assistantLabel)
        .accessibilityHint(l10n.assistantTouchHint)
    }

    private func timelineTabView(profile: DeviceLayoutProfile) -> some View {
        NavigationStack(path: $timelinePath) {
            timelineOverviewView(profile: profile)
                .navigationDestination(for: TimelineRoute.self) { route in
                    switch route {
                    case .readiness:
                        readinessTabView(profile: profile, isPushed: true)
                            .navigationTitle(l10n.tabTitle(.readiness))
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar(.visible, for: .navigationBar)
                    case .day(let date):
                        statsDayDetailScreen(date: date, profile: profile)
                            .navigationTitle(date.formatted(.dateTime.month(.abbreviated).day().locale(currentLocale)))
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar(.visible, for: .navigationBar)
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func timelineOverviewView(profile: DeviceLayoutProfile) -> some View {
        let rangeRecords = filteredStatsRecords
        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 16) {
                insightsBuddyEntryCard()
                // Card 3: Focus Duration Distribution with Day / Week / Month
                VStack(spacing: 14) {
                    HStack(spacing: 8) {
                        Text(l10n.statsDistributionTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        if statsRange == .day {
                            Button {
                                openStatsDayDetail(statsAnchorDate)
                            } label: {
                                Text(statsRangeDateLabel)
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                                    .lineLimit(1)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint(l10n.statsDayDetailHint)
                        } else {
                            Text(statsRangeDateLabel)
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        Button { shiftStatsAnchor(-1) } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.primary)
                                .frame(width: 30, height: 30)
                                .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, interactive: true)
                        }
                        .buttonStyle(.plain)
                        Button { shiftStatsAnchor(1) } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.primary.opacity(canShiftStatsForward ? 1.0 : 0.3))
                                .frame(width: 30, height: 30)
                                .adaptiveCapsuleSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, interactive: true)
                        }
                        .buttonStyle(.plain)
                        .disabled(!canShiftStatsForward)
                    }
                    Picker("", selection: $statsRange) {
                        ForEach(StatsRange.allCases) { r in
                            Text(statsRangeLabel(r)).tag(r)
                        }
                    }
                    .pickerStyle(.segmented)
                    .id("\(appLanguage.rawValue)-stats-range")

                    switch statsRange {
                    case .day:
                        if !rangeRecords.isEmpty {
                            VStack(spacing: 10) {
                                CustomTodayPieChart(
                                    records: rangeRecords,
                                    accentColor: accentColor,
                                    l10n: l10n,
                                    showsName: dayPieShowsNames
                                )
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        dayPieShowsNames.toggle()
                                    }
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(dayPieShowsNames ? l10n.chartNameLabel : l10n.chartDurationValue)
                                .accessibilityHint(l10n.chartTapHint)

                                statsRecordRows(date: statsAnchorDate)
                            }
                        } else {
                            statsEmptyState
                        }
                    case .week:
                        statsWeekList
                    case .month:
                        statsMonthCalendar
                    }
                }
                .padding(16)
                .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                // Card 4: Monthly Hourly Focus Distribution Bar Chart (番茄 ToDo style)
                hourlyBarChartCard

            }
            .padding(.top, headerContentClearance + 8)
            .padding(.horizontal, profile.horizontalMargin)
            .padding(.bottom, useLiquidGlass ? 110 : 86)
            .frame(maxWidth: profile.contentMaxWidth).frame(maxWidth: .infinity)
        }
        .scrollDisabled(false)
        .scrollBounceBehavior(.always, axes: .vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var statsEmptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.pie")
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

    private var statsWeekList: some View {
        let dates = statsWeekDates
        let maxTotal = max(1, dates.map { date in
            records(on: date).reduce(0) { $0 + $1.durationSeconds }
        }.max() ?? 1)
        return VStack(spacing: 7) {
            ForEach(dates, id: \.self) { date in
                let dayRecords = records(on: date)
                let total = dayRecords.reduce(0) { $0 + $1.durationSeconds }
                let selected = selectedStatsDetailDate.map { Calendar.current.isDate($0, inSameDayAs: date) } ?? false
                Button {
                    openStatsDayDetail(date)
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(date.formatted(.dateTime.weekday(.abbreviated).locale(currentLocale)))
                                .font(.caption.weight(selected ? .bold : .medium))
                                .foregroundStyle(selected ? accentColor : .secondary)
                                .lineLimit(1)
                            Text(date.formatted(.dateTime.month(.twoDigits).day(.twoDigits).locale(currentLocale)))
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.tertiary)
                        }
                        .frame(width: 52, alignment: .leading)

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.primary.opacity(0.07))
                                    .frame(height: 9)
                                if total > 0 {
                                    Capsule()
                                        .fill(accentColor)
                                        .frame(width: max(5, proxy.size.width * CGFloat(total) / CGFloat(maxTotal)), height: 9)
                                        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: total)
                                }
                            }
                            .frame(maxHeight: .infinity)
                        }
                        .frame(height: 20)

                        Text(total > 0 ? l10n.formatShortDuration(total) : "—")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(total > 0 ? accentColor : Color.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(width: 58, alignment: .trailing)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.primary.opacity(0.045))
                        }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(date.formatted(.dateTime.weekday(.wide).month().day().locale(currentLocale))) · \(l10n.formatShortDuration(total)) · \(l10n.taskSessionCount(dayRecords.count))")
            }
        }
        .frame(maxWidth: .infinity)
        .adaptiveGlassContainer(useLiquidGlass: useLiquidGlass, spacing: 6)
    }

    private var statsMonthCalendar: some View {
        var calendar = Calendar.current
        calendar.locale = currentLocale
        let weekdaySymbols = calendar.shortStandaloneWeekdaySymbols
        let splitIndex = calendar.firstWeekday - 1
        let orderedSymbols = Array(weekdaySymbols[splitIndex...]) + Array(weekdaySymbols[..<splitIndex])
        let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 7)
        return VStack(spacing: 10) {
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
                        let total = dayRecords.reduce(0) { $0 + $1.durationSeconds }
                        let isSelected = selectedStatsDetailDate.map { calendar.isDate($0, inSameDayAs: date) } ?? false
                        Button {
                            openStatsDayDetail(date)
                        } label: {
                            VStack(spacing: 4) {
                                Text("\(calendar.component(.day, from: date))")
                                    .font(.system(size: 13, weight: isSelected ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(isSelected ? Color.white : .primary)
                                    .frame(width: 34, height: 34)
                                    .background {
                                        Circle()
                                            .fill(isSelected ? accentColor : Color.primary.opacity(0.045))
                                    }
                                    .overlay {
                                        Circle().strokeBorder(
                                            isSelected ? Color.clear : accentColor.opacity(total > 0 ? 0.48 : 0.12),
                                            lineWidth: total > 0 ? 1.25 : 0.75
                                        )
                                    }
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
                            .frame(height: 46)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(date.formatted(.dateTime.year().month(.wide).day().weekday(.wide).locale(currentLocale))) · \(l10n.taskSessionCount(dayRecords.count)) · \(l10n.formatShortDuration(total))")
                    } else {
                        Color.clear.frame(height: 46)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func statsRecordRows(date: Date) -> some View {
        let dayRecords = records(on: date)
        if dayRecords.isEmpty {
            Text(l10n.statsEmptyDayRecords)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        } else {
            ForEach(dayRecords) { rec in
                LiquidSwipeDeleteRow(
                    rowKey: "rec_\(rec.id.uuidString)",
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: effectiveColorScheme,
                    swipeMinimumDistance: 24,
                    horizontalIntentRatio: 1.75,
                    l10n: l10n,
                    activeSwipedKey: $activeSwipedKey,
                    onTapCard: nil,
                    onConfirmDelete: {
                        records.removeAll { $0.id == rec.id }
                        saveRecords()
                    }
                ) {
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(hex: rec.colorHex) ?? accentColor)
                            .frame(width: 4, height: 38)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(rec.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text("\(rec.completedAt.formatted(.dateTime.hour().minute().locale(currentLocale))) · \(l10n.modeLabel(rec.mode))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let taskName = rec.taskTitleSnapshot ?? tasks.first(where: { $0.id == rec.taskID })?.title {
                                Text(taskName)
                                    .font(.caption2)
                                    .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                                    .lineLimit(1)
                            }
                        }
                        Spacer()
                        Text(l10n.formatShortDuration(rec.durationSeconds))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }

            }
        }
    }

    private func statsDayDetailScreen(date: Date, profile: DeviceLayoutProfile) -> some View {
        let dayRecords = records(on: date)
        let total = dayRecords.reduce(0) { $0 + $1.durationSeconds }
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Spacer()
                    Text("\(l10n.taskSessionCount(dayRecords.count)) · \(l10n.formatShortDuration(total))")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(date.formatted(.dateTime.year().month(.wide).day().weekday(.wide).locale(currentLocale)))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)
                    HStack(spacing: 8) {
                        Label(l10n.taskSessionCount(dayRecords.count), systemImage: "timer")
                        Spacer()
                        Text(l10n.formatShortDuration(total))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(16)
                .adaptiveRoundedSurface(
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: effectiveColorScheme,
                    cornerRadius: AppRadius.card
                )

                VStack(alignment: .leading, spacing: 12) {
                    Text(l10n.statsDetailSectionTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    if dayRecords.isEmpty {
                        statsEmptyState
                    } else {
                        statsRecordRows(date: date)
                    }
                }
                .padding(16)
                .adaptiveRoundedSurface(
                    useLiquidGlass: useLiquidGlass,
                    colorScheme: effectiveColorScheme,
                    cornerRadius: AppRadius.card
                )
            }
            .padding(.top, 16)
            .padding(.horizontal, profile.horizontalMargin)
            .padding(.bottom, 28)
            .frame(maxWidth: profile.contentMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .scrollDisabled(false)
        .scrollBounceBehavior(.always, axes: .vertical)
    }

    private var hourlyBarChartCard: some View {
        let bins = monthlyHourlyBins
        let maxMinutes = max(1, bins.map(\.minutes).max() ?? 1)
        let hasData = bins.contains(where: { $0.minutes > 0 })
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text(l10n.statsHourlyTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(statsMonthLabel)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: effectiveColorScheme))
                    .lineLimit(1)
                Spacer(minLength: 4)
            }

            if hasData {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 12) {
                        ForEach(bins, id: \.hour) { bin in
                            let ratio = CGFloat(bin.minutes) / CGFloat(maxMinutes)
                            let isPeak = bin.minutes > 0 && bin.minutes == maxMinutes
                            VStack(spacing: 6) {
                                Text(bin.minutes > 0 ? "\(bin.minutes)" : "")
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(isPeak ? accentColor : .secondary)
                                    .frame(height: 14)
                                ZStack(alignment: .bottom) {
                                    Capsule()
                                        .fill(Color.primary.opacity(0.06))
                                        .frame(width: 20, height: 112)
                                    if bin.minutes > 0 {
                                        Capsule()
                                            .fill(isPeak ? accentColor : accentColor.opacity(0.42))
                                            .frame(width: 20, height: max(10, 112 * ratio))
                                            .animation(.spring(response: 0.35, dampingFraction: 0.80), value: bin.minutes)
                                    }
                                }
                                Text(l10n.statsHourLabel(bin.hour))
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .fixedSize()
                            }
                            .frame(minWidth: 28)
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 2)
                }
                HStack {
                    Spacer()
                    Text("\(maxMinutes) \(l10n.statsMinUnit)")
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
        .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)
    }

    private func settingsTabView(profile: DeviceLayoutProfile) -> some View {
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
                }.padding(16).adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(l10n.mottoSection).font(.subheadline.weight(.semibold))
                        Spacer()
                        if mottoJustSaved {
                            Label(l10n.saved, systemImage: "checkmark.circle.fill").font(.caption.weight(.semibold)).foregroundStyle(.green).transition(.opacity)
                        }
                    }
                    TextField(l10n.mottoPlaceholder, text: $mottoDraft).font(.subheadline).focused($mottoFocused).submitLabel(.done)
                        .onSubmit { saveMotto() }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous).fill(Color.primary.opacity(0.08)))
                        .contentShape(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous))
                        .onTapGesture { mottoFocused = true }
                    HStack(spacing: 10) {
                        Button { mottoDraft = ""; customMotto = "" } label: {
                            Text(l10n.clear).font(.caption.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.vertical, 8)
                                .background(Capsule().fill(Color.primary.opacity(0.10))).contentShape(Capsule())
                        }.buttonStyle(SpringCapsuleStyle())
                        Button { saveMotto() } label: {
                            Text(l10n.save).font(.caption.weight(.semibold)).foregroundStyle(focusContrastForeground(for: accentColor, colorScheme: effectiveColorScheme)).frame(maxWidth: .infinity).padding(.vertical, 8)
                                .background(Capsule().fill(accentColor)).contentShape(Capsule())
                        }.buttonStyle(SpringCapsuleStyle())
                    }
                }.padding(16).adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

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
                .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 9) {
                    Text(l10n.moriAIConsentTitle).font(.subheadline.weight(.semibold))
                    HStack(spacing: 10) {
                        Text(moriAIConsentedEndpoint == resolvedMoriAIEndpoint
                             ? l10n.moriAIConsentGranted
                             : l10n.moriAIConsentPending)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        if !moriAIConsentedEndpoint.isEmpty {
                            Button(l10n.moriAIConsentRevoke) {
                                moriAIConsentedEndpoint = ""
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(focusReadableAccent(for: .red, colorScheme: effectiveColorScheme))
                            .buttonStyle(.plain)
                        }
                    }
                    Text(l10n.moriAIConsentHint)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 9) {
                    Text(l10n.moriAIEndpointTitle).font(.subheadline.weight(.semibold))
                    TextField(l10n.moriAIEndpointPlaceholder, text: $moriAIEndpoint)
                        .font(.subheadline)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.inner, interactive: true)
                    Text(l10n.moriAIEndpointHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.languageSection).font(.subheadline.weight(.semibold)).padding(.horizontal, 16)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(AppLanguage.allCases) { lang in
                                let selected = appLanguage == lang
                                Button { languageRaw = lang.rawValue } label: {
                                    Text(lang.nativeName).font(.caption.weight(.semibold)).foregroundStyle(.primary).lineLimit(1).fixedSize()
                                        .padding(.horizontal, 14).padding(.vertical, 8)
                                        .background(Capsule().fill(selected ? accentColor.opacity(0.22) : Color.primary.opacity(effectiveColorScheme == .dark ? 0.14 : 0.08)))
                                        .overlay(Capsule().strokeBorder(selected ? accentColor : Color.primary.opacity(0.16), lineWidth: selected ? 1.5 : 0.75))
                                        .contentShape(Capsule())
                                }.buttonStyle(SpringCapsuleStyle())
                            }
                        }.padding(.horizontal, 16).padding(.vertical, 6)
                    }
                }.padding(.vertical, 14).adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 6) {
                    Text(l10n.themeColorSection).font(.subheadline.weight(.semibold)).padding(.horizontal, 16)
                    ColorSwatchCapsuleRow(swatches: ColorSwatchOption.themes, selectedHex: $themeHex, customPickerColor: $customThemeColor, accentColor: accentColor, effectiveColorScheme: effectiveColorScheme, l10n: l10n)
                }.padding(.vertical, 14).adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(alignment: .leading, spacing: 10) {
                    Text(l10n.bgColorSection).font(.subheadline.weight(.semibold)).padding(.horizontal, 16)
                    ColorSwatchCapsuleRow(swatches: ColorSwatchOption.backgrounds, selectedHex: $bgHex, customPickerColor: $customBgColor, accentColor: accentColor, effectiveColorScheme: effectiveColorScheme, l10n: l10n, isSuppressed: hasActiveBgImage, onSelectPreset: { activeBgImageID = ""; bgImageBlur = 0 })
#if canImport(UIKit)
                    let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(savedBgImages) { item in
                            let isSelected = activeBgImageID == item.id
                            let isConfirmDelete = confirmDeleteBgID == item.id
                            ZStack(alignment: .topTrailing) {
                                Button {
                                    confirmDeleteBgID = nil; confirmDeleteBgTask?.cancel()
                                    withAnimation(.easeInOut(duration: 0.22)) { activeBgImageID = item.id }
                                } label: {
                                    Group {
                                        if let thumb = bgImageCache[item.id] { Image(uiImage: thumb).resizable().scaledToFill() }
                                        else { Color.primary.opacity(0.08) }
                                    }.frame(height: 56).frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous).strokeBorder(isConfirmDelete ? Color.red : (isSelected ? accentColor : Color.primary.opacity(0.14)), lineWidth: (isSelected || isConfirmDelete) ? 2.5 : 0.75))
                                    .contentShape(RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous))
                                }.buttonStyle(SpringCapsuleStyle(shape: RoundedRectangle(cornerRadius: AppRadius.inner, style: .continuous)))
                                Button { handleBgDeleteTap(item) } label: {
                                    Image(systemName: isConfirmDelete ? "trash.circle.fill" : "xmark.circle.fill").font(.system(size: isConfirmDelete ? 16 : 14))
                                        .symbolRenderingMode(.palette).foregroundStyle(.white, isConfirmDelete ? Color.red : Color.black.opacity(0.55))
                                        .frame(width: 22, height: 22).contentShape(Circle())
                                }.offset(x: 6, y: -6)
                            }
                        }
                        if savedBgImages.count < maxSavedBgImages {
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
#endif
                    if hasActiveBgImage {
                        VStack(spacing: 6) {
                            HStack { Text(l10n.bgBlur).font(.caption.weight(.semibold)).foregroundStyle(.secondary); Spacer(); Text("\(Int(bgImageBlur))").font(.caption.monospacedDigit()).foregroundStyle(.secondary) }
                            Slider(value: $bgImageBlur, in: 0...35).tint(accentColor)
                        }.padding(.horizontal, 16).padding(.top, 2)
                    }
                }.padding(.vertical, 14).adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)

                VStack(spacing: 12) {
                    Toggle(isOn: $soundEnabled) { Text(l10n.completionSound).font(.subheadline.weight(.medium)) }.padding(.horizontal, 16)
                        .onChange(of: soundEnabled) { _, enabled in if enabled { UISounds.playCompletion(id: selectedSoundID) } }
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
                                            .contentShape(Capsule())
                                    }.buttonStyle(SpringCapsuleStyle())
                                }
                            }.padding(.horizontal, 16).padding(.vertical, 4)
                        }
                    }
                }.padding(.vertical, 14).adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: effectiveColorScheme, cornerRadius: AppRadius.card)
                .compatHapticSelection(selectedSoundID)
            }
            .padding(.top, headerContentClearance + 8)
            .padding(.horizontal, profile.horizontalMargin)
            .padding(.bottom, useLiquidGlass ? 110 : 86)
            .frame(maxWidth: profile.contentMaxWidth).frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder
    private func bottomDock(profile: DeviceLayoutProfile) -> some View {
        if useLiquidGlass {
#if canImport(UIKit)
            NativeLiquidTabBar(selectedTab: Binding(get: { selectedTab.primaryDockTab }, set: { selectedTab = $0 }), tabs: DockTab.primaryTabs, accentColor: UIColor(accentColor), titles: DockTab.primaryTabs.map { l10n.tabTitle($0) }, forceCompactTraits: horizontalSizeClass != .regular)
                .frame(maxWidth: .infinity).frame(height: 58)
#else
            FrostedEdgeDock(selectedTab: Binding(get: { selectedTab.primaryDockTab }, set: { selectedTab = $0 }), accentColor: accentColor, colorScheme: effectiveColorScheme, l10n: l10n, maxWidth: profile.dockMaxWidth)
#endif
        } else {
            FrostedEdgeDock(selectedTab: $selectedTab, accentColor: accentColor, colorScheme: effectiveColorScheme, l10n: l10n, maxWidth: profile.dockMaxWidth)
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
        bgImageCache.removeValue(forKey: item.id); bgImageIsDark.removeValue(forKey: item.id)
        BackgroundGalleryStore.delete(item.filename)
#endif
        savedBgImages.removeAll { $0.id == item.id }
        if activeBgImageID == item.id { activeBgImageID = ""; bgImageBlur = 0 }
        saveBgGallery()
    }

    private func saveBgGallery() {
        if let data = try? JSONEncoder().encode(savedBgImages), let json = String(data: data, encoding: .utf8) { savedBgImagesJSON = json }
    }

    private func handleWidgetCommand() {
        guard didLoadData, scenePhase == .active,
              let command = FocusWidgetSharedStore.consumeCommand() else { return }
        switch command {
        case "sync":
            restoreTimerFromWidgetSnapshotIfNeeded(force: true)
        case "finish":
            restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
            finishSession(completedNaturally: false)
        case "finishCompleted":
            restoreTimerFromWidgetSnapshotIfNeeded(force: true, allowInactive: true)
            finishSession(completedNaturally: true)
        default:
            break
        }
    }

    private func restoreTimerFromWidgetSnapshotIfNeeded(force: Bool = false, allowInactive: Bool = false) {
        guard force || (!isRunning && !isPaused) else { return }
        let snapshot = FocusWidgetSharedStore.load()
        guard snapshot.isRunning || snapshot.isPaused || allowInactive else { return }
        hasStartedSessionBefore = true
        mode = ClockMode(rawValue: snapshot.modeRaw) ?? .countdown
        totalSessionSeconds = max(1, snapshot.totalSeconds)
        activeSessionTaskTitle = snapshot.title
        activeSessionColorHex = snapshot.colorHex
        activeSessionTaskID = snapshot.taskID
        isBreakMode = !(snapshot.isFocusSession ?? true)
        isPaused = snapshot.isPaused
        isRunning = snapshot.isRunning
        let now = Date()
        if mode == .countdown {
            targetEndDate = snapshot.isRunning ? snapshot.endDate : nil
            remainingSeconds = snapshot.remainingSeconds(at: now)
            sessionStartDate = nil
        } else {
            sessionStartDate = snapshot.isRunning ? snapshot.startDate : nil
            elapsedSeconds = snapshot.elapsedSeconds(at: now)
            accumulatedElapsedSeconds = elapsedSeconds
            targetEndDate = nil
        }
    }

    private func syncHomeWidget() {
        let snapshot = FocusWidgetSnapshot(
            modeRaw: mode.rawValue,
            title: currentSessionTitle,
            colorHex: activeColorHexString,
            isRunning: isRunning,
            isPaused: isPaused,
            totalSeconds: max(1, totalSessionSeconds),
            endDate: targetEndDate,
            startDate: sessionStartDate,
            frozenSeconds: mode == .countdown ? remainingSeconds : elapsedSeconds,
            updatedAt: Date(),
            todayFocusSeconds: records.filter { Calendar.current.isDate($0.completedAt, inSameDayAs: Date()) }.reduce(0) { $0 + $1.durationSeconds },
            isFocusSession: !isBreakMode,
            taskID: (isRunning || isPaused) ? activeSessionTaskID : selectedTask?.id,
            languageRaw: appLanguage.rawValue
        )
        FocusWidgetSharedStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func switchMode(to newMode: ClockMode) {
        guard !isRunning && !isPaused && newMode != mode else { return }
        if let selectedTaskID,
           let taskIndex = tasks.firstIndex(where: { $0.id == selectedTaskID }) {
            tasks[taskIndex].mode = newMode
            saveTasks()
        }
        withAnimation(.compatSnappy(duration: 0.28)) {
            mode = newMode; showDurationWheel = false; isDraggingWheel = false
            confirmEndInline = false; confirmEndTask?.cancel()
            targetEndDate = nil; sessionStartDate = nil; accumulatedElapsedSeconds = 0
            isBreakMode = false
            if newMode == .countdown {
                let safeMins = max(1, focusMinutes)
                remainingSeconds = safeMins * 60; totalSessionSeconds = safeMins * 60
            } else { elapsedSeconds = 0 }
        }
        syncHomeWidget()
    }

    private func resetToFocusMinutes() {
        let mins = max(1, focusMinutes)
        totalSessionSeconds = mins * 60
        remainingSeconds = mins * 60
        elapsedSeconds = 0
    }

    private func startSession() {
        hasStartedSessionBefore = true
        confirmEndInline = false; confirmEndTask?.cancel()
        showDurationWheel = false; isDraggingWheel = false
        let now = Date()
        let taskForSession = isBreakMode ? nil : selectedTask
        activeSessionTaskID = taskForSession?.id
        activeSessionTaskTitle = taskForSession?.title ?? (isBreakMode ? l10n.rest : l10n.focus)
        activeSessionColorHex = taskForSession?.colorHex ?? themeHex
        if !isBreakMode { applyMoriEvent(.focusStarted) }
        if mode == .countdown {
            let mins = min(720, max(1, totalSessionSeconds >= 60 ? totalSessionSeconds / 60 : focusMinutes))
            totalSessionSeconds = mins * 60
            remainingSeconds = totalSessionSeconds
            wheelHours = mins / 60; wheelMinutes = mins % 60
            targetEndDate = now.addingTimeInterval(TimeInterval(totalSessionSeconds))
            sessionStartDate = nil; accumulatedElapsedSeconds = 0
        } else {
            elapsedSeconds = 0; accumulatedElapsedSeconds = 0
            sessionStartDate = now; targetEndDate = nil
        }
        hapticMediumTrigger += 1
        withAnimation(.spring(response: 0.44, dampingFraction: 0.76)) { isRunning = true; isPaused = false }
        FocusLiveActivityManager.start(mode: mode, title: currentSessionTitle, colorHex: activeColorHexString, totalSeconds: totalSessionSeconds, endDate: targetEndDate, startDate: sessionStartDate, langRaw: appLanguage.rawValue)
        syncHomeWidget()
    }

    private func togglePauseResume() {
        confirmEndInline = false; confirmEndTask?.cancel()
        hapticMediumTrigger += 1
        let now = Date()
        applyMoriEvent(isPaused ? .focusResumed : .focusPaused)
        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
            if isPaused {
                if mode == .countdown { targetEndDate = now.addingTimeInterval(TimeInterval(max(0, remainingSeconds))) }
                else { sessionStartDate = now.addingTimeInterval(-TimeInterval(accumulatedElapsedSeconds)) }
                isPaused = false; isRunning = true
            } else {
                if mode == .countdown, let end = targetEndDate { remainingSeconds = max(0, Int(ceil(end.timeIntervalSince(now)))); targetEndDate = nil }
                else if mode == .stopwatch, let start = sessionStartDate { accumulatedElapsedSeconds = max(0, Int(now.timeIntervalSince(start))); elapsedSeconds = accumulatedElapsedSeconds; sessionStartDate = nil }
                isPaused = true; isRunning = false
            }
        }
        FocusLiveActivityManager.update(mode: mode, title: currentSessionTitle, colorHex: activeColorHexString, totalSeconds: totalSessionSeconds, isPaused: isPaused, endDate: targetEndDate, startDate: sessionStartDate, frozenSeconds: mode == .countdown ? remainingSeconds : elapsedSeconds, langRaw: appLanguage.rawValue)
        syncHomeWidget()
    }

    private func finishSession(completedNaturally: Bool) {
        confirmEndTask?.cancel()
        let recordedSeconds: Int
        if mode == .countdown { recordedSeconds = completedNaturally ? totalSessionSeconds : max(0, totalSessionSeconds - remainingSeconds) }
        else { recordedSeconds = elapsedSeconds }
        let sessionTitle = currentSessionTitle
        let sessionColorHex = activeColorHexString
        let sessionMode = mode
        let sessionTotal = totalSessionSeconds
        let wasBreak = isBreakMode
        if !wasBreak {
            let minutes = Double(recordedSeconds) / 60.0
            applyMoriEvent(completedNaturally ? .focusCompleted(minutes: minutes) : .focusInterrupted(minutes: minutes))
        }
        let sessionTaskID = activeSessionTaskID
        let sessionTaskTitle = sessionTaskID == nil ? nil : activeSessionTaskTitle
        activeSessionTaskID = nil

        if !wasBreak && recordedSeconds >= 10 {
            let stateRaw = manualReadiness?.rawValue ?? (healthKitEnabled && healthKit.hasReadableData ? readinessSnapshot?.level.rawValue : nil)
            let rec = SessionRecord(
                title: sessionTitle, mode: sessionMode, durationSeconds: recordedSeconds,
                colorHex: sessionColorHex,
                plannedSeconds: sessionTotal,
                wasInterrupted: !completedNaturally,
                stateRaw: stateRaw,
                taskID: sessionTaskID,
                taskTitleSnapshot: sessionTaskTitle
            )
            records.append(rec)
            saveRecords()
        }

        FocusLiveActivityManager.end(completedNaturally: completedNaturally, mode: sessionMode, title: sessionTitle, colorHex: sessionColorHex, totalSeconds: sessionTotal, recordedSeconds: recordedSeconds, langRaw: appLanguage.rawValue)

        if completedNaturally {
            hapticSuccessTrigger += 1
            if soundEnabled { UISounds.playCompletion(id: selectedSoundID) }
        } else {
            hapticMediumTrigger += 1
        }

        if wasBreak {
            isBreakMode = false
            withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
                isRunning = false; isPaused = false; confirmEndInline = false
                targetEndDate = nil; sessionStartDate = nil; accumulatedElapsedSeconds = 0
                resetToFocusMinutes()
            }
            syncHomeWidget()
            return
        }

        withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
            isRunning = false; isPaused = false; confirmEndInline = false
            targetEndDate = nil; sessionStartDate = nil; accumulatedElapsedSeconds = 0
            if mode == .countdown {
                let mins = max(1, focusMinutes)
                remainingSeconds = mins * 60; totalSessionSeconds = mins * 60
            } else { elapsedSeconds = 0 }
        }
        syncHomeWidget()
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

    private func handleTick() { syncTimerWithClock() }

    private func persistReadinessSnapshot(_ snap: ReadinessSnapshot) {
        if let data = try? JSONEncoder().encode(snap), let json = String(data: data, encoding: .utf8) {
            readinessSnapshotJSON = json
        }
    }

    private func loadDataIfNeeded() {
        guard !didLoadData else { return }
        didLoadData = true
        if !GlassAppearance.supportsLiquidGlass { glassAppearanceRaw = GlassAppearance.frosted.rawValue }
        else if glassAppearanceRaw == "auto" { glassAppearanceRaw = GlassAppearance.osDefault.rawValue }
        mottoDraft = customMotto
        if let savedTheme = Color(hex: themeHex) { customThemeColor = savedTheme }
        if let savedBg = Color(hex: bgHex), !bgHex.isEmpty { customBgColor = savedBg }
        if !isRunning && !isPaused {
            let safeMins = max(1, focusMinutes)
            wheelHours = safeMins / 60; wheelMinutes = safeMins % 60
            totalSessionSeconds = safeMins * 60; remainingSeconds = totalSessionSeconds
        }
        if let data = recordsJSON.data(using: .utf8), let decoded = try? JSONDecoder().decode([SessionRecord].self, from: data) { records = decoded }
        if let data = tasksJSON.data(using: .utf8), let decoded = try? JSONDecoder().decode([FocusTask].self, from: data) { tasks = decoded }
        if let data = readinessSnapshotJSON.data(using: .utf8), let decoded = try? JSONDecoder().decode(ReadinessSnapshot.self, from: data) { readinessSnapshot = decoded }
        if let data = moriIndividualStateJSON.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(MoriIndividualState.self, from: data) {
            moriIndividualState = decoded
        }
        restoreTimerFromWidgetSnapshotIfNeeded()
#if canImport(UIKit)
        if let data = savedBgImagesJSON.data(using: .utf8), let decoded = try? JSONDecoder().decode([SavedBgImageItem].self, from: data), !decoded.isEmpty {
            let originalCount = decoded.count
            Task {
                let result = await Task.detached(priority: .utility) { () -> ([SavedBgImageItem], [String: UIImage], [String: Bool]) in
                    var validItems: [SavedBgImageItem] = []
                    var loadedImages: [String: UIImage] = [:]
                    var loadedDarkFlags: [String: Bool] = [:]
                    for item in decoded {
                        if let img = BackgroundGalleryStore.load(item.filename) {
                            validItems.append(item); loadedImages[item.id] = img; loadedDarkFlags[item.id] = img.isDarkImage()
                        }
                    }
                    return (validItems, loadedImages, loadedDarkFlags)
                }.value
                let (validItems, loadedImages, loadedDarkFlags) = result
                let pruned = validItems.count != originalCount
                savedBgImages = validItems; bgImageCache = loadedImages; bgImageIsDark = loadedDarkFlags
                if !activeBgImageID.isEmpty && loadedImages[activeBgImageID] == nil { activeBgImageID = ""; bgImageBlur = 0 }
                if pruned { saveBgGallery() }
            }
        }
#endif
    }

    private func saveRecords() {
        if let data = try? JSONEncoder().encode(records), let json = String(data: data, encoding: .utf8) { recordsJSON = json }
    }

    private func syncSelectedTaskAfterTaskMutation() {
        guard let selectedTaskID else { return }
        let updatedTask = tasks.first { task in
            task.id == selectedTaskID && !task.isCompleted
        }
        guard let updatedTask else {
            self.selectedTaskID = nil
            return
        }
        guard !isRunning && !isPaused else { return }
        mode = updatedTask.mode
        focusMinutes = updatedTask.estimatedMinutes
        wheelHours = updatedTask.estimatedMinutes / 60
        wheelMinutes = updatedTask.estimatedMinutes % 60
        totalSessionSeconds = updatedTask.estimatedMinutes * 60
        remainingSeconds = totalSessionSeconds
        elapsedSeconds = 0
    }

    private func saveTasks() {
        if let data = try? JSONEncoder().encode(tasks), let json = String(data: data, encoding: .utf8) { tasksJSON = json }
    }

}

// MARK: - Preview

struct ContentView_Previews: PreviewProvider {
    static var previews: some View { ContentView() }
}
