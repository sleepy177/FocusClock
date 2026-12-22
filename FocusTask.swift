import SwiftUI


private extension L10n {
    var taskCreateTitle: String { taskText("新建任务", "New Task", "새 작업", "新しいタスク", "Новая задача") }
    var taskEditTitle: String { taskText("编辑任务", "Edit Task", "작업 편집", "タスクを編集", "Изменить задачу") }
    var taskBoardSubtitle: String { taskText("设置专注模式、时长和任务属性", "Set focus mode, duration, and task details", "집중 모드, 시간 및 작업 속성 설정", "集中モード、時間、タスク属性を設定", "Настройте режим, длительность и параметры задачи") }
    var taskEmptyTitle: String { taskText("还没有进行中的任务", "No active tasks", "진행 중인 작업이 없습니다", "進行中のタスクはありません", "Нет активных задач") }
    var taskEmptyHint: String { taskText("创建任务后，点击任务即可将它带入专注计时。", "Create a task, then tap it to use it in the focus timer.", "작업을 만든 뒤 탭하면 집중 타이머에 연결됩니다.", "タスクを作成してタップすると集中タイマーに設定できます。", "Создайте задачу и нажмите на неё, чтобы связать с таймером.") }
    var taskActive: String { taskText("进行中", "Active", "진행 중", "進行中", "Активные") }
    var taskCompleted: String { taskText("已完成", "Completed", "완료", "完了", "Завершённые") }
    var taskContent: String { taskText("任务内容", "Task Details", "작업 내용", "タスク内容", "Описание задачи") }
    var taskNamePlaceholder: String { taskText("任务名称", "Task name", "작업 이름", "タスク名", "Название задачи") }
    var taskDescriptionHint: String { taskText("写下这次准备完成的具体事项，方便之后把专注记录归到对应任务。", "Describe what you plan to complete so focus sessions can be linked to this task.", "완료할 구체적인 내용을 적어 집중 기록을 이 작업에 연결하세요.", "取り組む内容を入力すると、集中記録をこのタスクに関連付けられます。", "Опишите задачу, чтобы связывать с ней сеансы фокусировки.") }
    var taskCategoryPlaceholder: String { taskText("类别（例如：数学、工作、阅读）", "Category (e.g. study, work, reading)", "분류 (예: 공부, 업무, 독서)", "カテゴリ（例：勉強、仕事、読書）", "Категория (например, учёба, работа, чтение)") }
    var taskCategoryHint: String { taskText("类别会作为任务类型数据，供助手理解你的任务内容，并用于后续专注表现与时间分配分析；不填写也可以。", "The category helps classify tasks and analyze focus performance and time allocation. It is optional.", "분류는 작업 유형과 집중 성과 및 시간 배분 분석에 사용되며 선택 사항입니다.", "カテゴリはタスクの分類や集中状況・時間配分の分析に使われます。入力は任意です。", "Категория помогает классифицировать задачи и анализировать фокус и распределение времени. Необязательно.") }
    var taskModeDuration: String { taskText("模式与时长", "Mode & Duration", "모드 및 시간", "モードと時間", "Режим и длительность") }
    var taskTimerMode: String { taskText("计时模式", "Timer Mode", "타이머 모드", "タイマーモード", "Режим таймера") }
    var taskPlannedDuration: String { taskText("计划专注时长", "Planned Focus Duration", "계획 집중 시간", "予定集中時間", "Планируемое время фокуса") }
    var taskTargetDuration: String { taskText("目标参考时长", "Target Duration", "목표 시간", "目標時間", "Целевое время") }
    var taskProperties: String { taskText("任务属性", "Task Properties", "작업 속성", "タスク属性", "Параметры задачи") }
    var taskPriority: String { taskText("优先级", "Priority", "우선순위", "優先度", "Приоритет") }
    var taskCognitiveLoadHint: String { taskText("用于记录任务本身的思考强度，帮助助手分析不同负荷下的专注表现。", "Records the task's cognitive demand to help analyze focus performance at different load levels.", "작업의 인지적 부담을 기록해 부하 수준별 집중 성과를 분석합니다.", "タスクの思考負荷を記録し、負荷レベル別の集中状況を分析します。", "Фиксирует когнитивную нагрузку задачи для анализа эффективности фокуса.") }
    var taskColor: String { taskText("任务颜色", "Task Color", "작업 색상", "タスクの色", "Цвет задачи") }
    var taskChooseColor: String { taskText("选择任务颜色", "Choose task color", "작업 색상 선택", "タスクの色を選択", "Выбрать цвет задачи") }
    var taskSetDueDate: String { taskText("设置截止日期", "Set Due Date", "마감일 설정", "期限を設定", "Установить срок") }
    var taskDueDate: String { taskText("截止日期", "Due Date", "마감일", "期限", "Срок") }
    var taskReopen: String { taskText("重新打开任务", "Reopen Task", "작업 다시 열기", "タスクを再開", "Открыть задачу снова") }
    var taskMarkComplete: String { taskText("标记完成", "Mark Complete", "완료로 표시", "完了にする", "Отметить выполненной") }
    var taskEdit: String { taskText("编辑任务", "Edit Task", "작업 편집", "タスクを編集", "Изменить задачу") }
    var taskDelete: String { taskText("删除任务", "Delete Task", "작업 삭제", "タスクを削除", "Удалить задачу") }
    func taskDurationStepper(_ minutes: Int) -> String { taskText("时长：\(minutes) 分钟", "Duration: \(minutes) min", "시간: \(minutes)분", "時間：\(minutes)分", "Длительность: \(minutes) мин") }
    func taskPriorityDescription(_ priority: FocusTaskPriority) -> String {
        switch priority {
        case .low: return taskText("低优先级", "Low priority", "낮은 우선순위", "低優先度", "Низкий приоритет")
        case .normal: return taskText("普通优先级", "Normal priority", "보통 우선순위", "標準の優先度", "Обычный приоритет")
        case .high: return taskText("高优先级", "High priority", "높은 우선순위", "高優先度", "Высокий приоритет")
        }
    }
    func priorityName(_ priority: FocusTaskPriority) -> String {
        switch priority {
        case .low: return taskText("低", "Low", "낮음", "低", "Низкий")
        case .normal: return taskText("普通", "Normal", "보통", "標準", "Обычный")
        case .high: return taskText("高", "High", "높음", "高", "Высокий")
        }
    }
    func taskText(_ zh: String, _ en: String, _ ko: String, _ ja: String, _ ru: String) -> String {
        switch lang {
        case .zhHans: return zh
        case .en: return en
        case .ko: return ko
        case .ja: return ja
        case .ru: return ru
        }
    }
}


enum FocusTaskPriority: String, Codable, CaseIterable, Identifiable {
    case low, normal, high
    var id: String { rawValue }
    var title: String {
        switch self {
        case .low: return "低"
        case .normal: return "普通"
        case .high: return "高"
        }
    }
}

struct FocusTask: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var category: String
    var priority: FocusTaskPriority
    var estimatedMinutes: Int
    var dueDate: Date?
    var isCompleted: Bool
    let createdAt: Date
    var mode: ClockMode
    var cognitiveLoad: CognitiveLoad
    var colorHex: String

    init(
        id: UUID = UUID(),
        title: String,
        category: String = "",
        priority: FocusTaskPriority = .normal,
        estimatedMinutes: Int = 25,
        dueDate: Date? = nil,
        isCompleted: Bool = false,
        createdAt: Date = Date(),
        mode: ClockMode = .countdown,
        cognitiveLoad: CognitiveLoad = .medium,
        colorHex: String = "#0A84FF"
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.priority = priority
        self.estimatedMinutes = min(720, max(1, estimatedMinutes))
        self.dueDate = dueDate
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.mode = mode
        self.cognitiveLoad = cognitiveLoad
        self.colorHex = colorHex
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, category, priority, estimatedMinutes, dueDate, isCompleted, createdAt
        case mode, cognitiveLoad, colorHex
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        category = (try? container.decode(String.self, forKey: .category)) ?? ""
        priority = (try? container.decode(FocusTaskPriority.self, forKey: .priority)) ?? .normal
        estimatedMinutes = min(720, max(1, (try? container.decode(Int.self, forKey: .estimatedMinutes)) ?? 25))
        dueDate = try? container.decodeIfPresent(Date.self, forKey: .dueDate)
        isCompleted = (try? container.decode(Bool.self, forKey: .isCompleted)) ?? false
        createdAt = (try? container.decode(Date.self, forKey: .createdAt)) ?? Date()
        mode = (try? container.decode(ClockMode.self, forKey: .mode)) ?? .countdown
        cognitiveLoad = (try? container.decode(CognitiveLoad.self, forKey: .cognitiveLoad)) ?? .medium
        colorHex = (try? container.decode(String.self, forKey: .colorHex)) ?? "#0A84FF"
    }
}

private struct TaskEditorRoute: Identifiable {
    let id = UUID()
    let task: FocusTask?
}

struct TaskFocusSummary: Identifiable {
    let task: FocusTask
    let totalSeconds: Int
    let sessionCount: Int
    var id: UUID { task.id }
}

struct TaskBoardView: View {
    @Binding var tasks: [FocusTask]
    let l10n: L10n
    let accentColor: Color
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let onSelect: (FocusTask) -> Void
    @State private var editorRoute: TaskEditorRoute?
    @State private var activeSwipedKey: String?
    @State private var optionsTaskID: UUID?

    private var activeTasks: [FocusTask] { tasks.filter { !$0.isCompleted } }
    private var completedTasks: [FocusTask] { tasks.filter { $0.isCompleted } }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Button {
                    editorRoute = TaskEditorRoute(task: nil)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(accentColor)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(accentColor.opacity(0.14)))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(l10n.taskCreateTitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(l10n.taskBoardSubtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(16)
                    .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 20, interactive: true)
                }
                .buttonStyle(.plain)

                if activeTasks.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "checklist")
                            .font(.system(size: 30))
                            .foregroundStyle(.secondary.opacity(0.65))
                        Text(l10n.taskEmptyTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(l10n.taskEmptyHint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(22)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 20)
                } else {
                    sectionHeader(l10n.taskActive, count: activeTasks.count)
                    ForEach(activeTasks) { task in
                        taskRow(task)
                    }
                }

                if !completedTasks.isEmpty {
                    sectionHeader(l10n.taskCompleted, count: completedTasks.count)
                    ForEach(completedTasks) { task in
                        taskRow(task)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .adaptiveGlassContainer(useLiquidGlass: useLiquidGlass, spacing: 14)
        .sheet(item: $editorRoute) { route in
            TaskEditorSheet(
                task: route.task,
                l10n: l10n,
                accentColor: accentColor,
                useLiquidGlass: useLiquidGlass,
                colorScheme: colorScheme
            ) { saved in
                if let index = tasks.firstIndex(where: { $0.id == saved.id }) {
                    tasks[index] = saved
                } else {
                    tasks.insert(saved, at: 0)
                }
            }
        }
    }

    private func sectionHeader(_ title: String, count: Int) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Text("\(count)")
                .font(.caption2.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.primary.opacity(0.08)))
            Spacer()
        }
        .padding(.horizontal, 3)
        .padding(.top, 5)
    }

    private func taskRow(_ task: FocusTask) -> some View {
        LiquidSwipeDeleteRow(
            rowKey: "task_\(task.id.uuidString)",
            useLiquidGlass: useLiquidGlass,
            colorScheme: colorScheme,
            interactiveContent: !task.isCompleted,
            wrapsGlassContainer: false,
            swipeMinimumDistance: 10,
            horizontalIntentRatio: 1.3,
            l10n: l10n,
            activeSwipedKey: $activeSwipedKey,
            onOptions: { optionsTaskID = task.id },
            onTapCard: {
                guard !task.isCompleted else { return }
                onSelect(task)
            },
            onConfirmDelete: {
                tasks.removeAll { $0.id == task.id }
            }
        ) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color(hex: task.colorHex) ?? accentColor)
                    .frame(width: 4, height: 38)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 7) {
                        Text(task.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .strikethrough(task.isCompleted)

                        if task.priority != .normal {
                            Text(l10n.priorityName(task.priority))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(task.priority == .high ? Color.orange : Color.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(task.priority == .high ? Color.orange.opacity(0.12) : Color.primary.opacity(0.06)))
                        }

                        Spacer(minLength: 4)
                    }

                    HStack(spacing: 6) {
                        if !task.category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(task.category)
                                .lineLimit(1)
                            Text("·")
                                .foregroundStyle(.tertiary)
                        }
                        Text(l10n.formatMinutes(task.estimatedMinutes))
                            .monospacedDigit()
                        Spacer(minLength: 0)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                if task.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.green)
                        .accessibilityLabel(l10n.taskCompleted)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contextMenu {
                Button(task.isCompleted ? l10n.taskReopen : l10n.taskMarkComplete, systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark") {
                    if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                        tasks[index].isCompleted.toggle()
                    }
                }
                Button(l10n.taskEdit, systemImage: "pencil") {
                    editorRoute = TaskEditorRoute(task: task)
                }
            }
        }
        .confirmationDialog(
            l10n.options,
            isPresented: Binding(
                get: { optionsTaskID == task.id },
                set: { if !$0 && optionsTaskID == task.id { optionsTaskID = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(
                task.isCompleted ? l10n.taskReopen : l10n.taskMarkComplete,
                systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark"
            ) {
                if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                    tasks[index].isCompleted.toggle()
                }
                optionsTaskID = nil
            }
            Button(l10n.taskEdit, systemImage: "pencil") {
                editorRoute = TaskEditorRoute(task: task)
                optionsTaskID = nil
            }
            Button(l10n.cancel, role: .cancel) { optionsTaskID = nil }
        }
    }
}

private struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var titleFocused: Bool

    let task: FocusTask?
    let l10n: L10n
    let accentColor: Color
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let onSave: (FocusTask) -> Void

    @State private var title: String
    @State private var category: String
    @State private var priority: FocusTaskPriority
    @State private var mode: ClockMode
    @State private var wheelHours: Int
    @State private var wheelMinutes: Int
    @State private var isDraggingWheel: Bool = false
    @State private var cognitiveLoad: CognitiveLoad
    @State private var selectedHex: String
    @State private var hasDueDate: Bool
    @State private var dueDate: Date

    private let colorOptions = ["#0A84FF", "#30B0C7", "#34C759", "#AF52DE", "#FF9500", "#FF375F"]
    private var durationMinutes: Int { min(720, max(1, wheelHours * 60 + wheelMinutes)) }
    private var selectedColor: Color { Color(hex: selectedHex) ?? accentColor }

    init(
        task: FocusTask?,
        l10n: L10n,
        accentColor: Color,
        useLiquidGlass: Bool,
        colorScheme: ColorScheme,
        onSave: @escaping (FocusTask) -> Void
    ) {
        self.task = task
        self.l10n = l10n
        self.accentColor = accentColor
        self.useLiquidGlass = useLiquidGlass
        self.colorScheme = colorScheme
        self.onSave = onSave

        let minutes = min(720, max(1, task?.estimatedMinutes ?? 25))
        _title = State(initialValue: task?.title ?? "")
        _category = State(initialValue: task?.category ?? "")
        _priority = State(initialValue: task?.priority ?? .normal)
        _mode = State(initialValue: task?.mode ?? .countdown)
        _wheelHours = State(initialValue: minutes / 60)
        _wheelMinutes = State(initialValue: minutes % 60)
        _cognitiveLoad = State(initialValue: task?.cognitiveLoad ?? .medium)
        _selectedHex = State(initialValue: task?.colorHex ?? "#0A84FF")
        _hasDueDate = State(initialValue: task?.dueDate != nil)
        _dueDate = State(initialValue: task?.dueDate ?? Date())
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.taskContent)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        TextField(l10n.taskNamePlaceholder, text: $title)
                            .textFieldStyle(.plain)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .tint(accentColor)
                            .focused($titleFocused)
                            .submitLabel(.next)
                            .textInputAutocapitalization(.sentences)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 12)
                            .background {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(Color.primary.opacity(0.06))
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.045), lineWidth: 0.7)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        Text(l10n.taskDescriptionHint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        TextField(l10n.taskCategoryPlaceholder, text: $category)
                            .textFieldStyle(.plain)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .tint(accentColor)
                            .textInputAutocapitalization(.never)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 12)
                            .background {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(Color.primary.opacity(0.06))
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.045), lineWidth: 0.7)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        Text(l10n.taskCategoryHint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.taskModeDuration)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Picker(l10n.taskTimerMode, selection: $mode) {
                            ForEach(ClockMode.allCases) { item in
                                Text(l10n.modeLabel(item)).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)

                        HStack {
                            Text(mode == .countdown ? l10n.taskPlannedDuration : l10n.taskTargetDuration)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(l10n.formatMinutes(durationMinutes))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(selectedColor)
                        }

                        HStack(spacing: 10) {
#if canImport(UIKit)
                            LiveScrollWheel(range: 0...12, unit: l10n.hourUnitShort, selection: $wheelHours, isDragging: $isDraggingWheel) { newHour in
                                if newHour == 12 && wheelMinutes > 0 {
                                    wheelMinutes = 0
                                } else if newHour == 0 && wheelMinutes == 0 {
                                    wheelMinutes = 1
                                }
                            }
                            LiveScrollWheel(range: 0...59, unit: l10n.minuteUnitShort, selection: $wheelMinutes, isDragging: $isDraggingWheel) { newMinute in
                                if wheelHours == 12 && newMinute > 0 {
                                    wheelHours = 11
                                } else if wheelHours == 0 && newMinute == 0 {
                                    wheelMinutes = 1
                                }
                            }
#else
                            Stepper(l10n.taskDurationStepper(durationMinutes), value: Binding(
                                get: { durationMinutes },
                                set: { value in
                                    let clamped = min(720, max(1, value))
                                    wheelHours = clamped / 60
                                    wheelMinutes = clamped % 60
                                }
                            ), in: 1...720, step: 5)
#endif
                        }
                    }
                    .padding(16)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.taskProperties)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        VStack(alignment: .leading, spacing: 7) {
                            Text(l10n.taskPriority).font(.caption).foregroundStyle(.secondary)
                            Picker(l10n.taskPriority, selection: $priority) {
                                ForEach(FocusTaskPriority.allCases) { item in
                                    Text(l10n.priorityName(item)).tag(item)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        VStack(alignment: .leading, spacing: 7) {
                            Text(l10n.cognitiveLoadLabel).font(.caption).foregroundStyle(.secondary)
                            Picker(l10n.cognitiveLoadLabel, selection: $cognitiveLoad) {
                                ForEach(CognitiveLoad.allCases) { item in
                                    Text(l10n.cognitiveLoadName(item)).tag(item)
                                }
                            }
                            .pickerStyle(.segmented)
                            Text(l10n.taskCognitiveLoadHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(16)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.taskColor)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        HStack(spacing: 0) {
                            ForEach(colorOptions, id: \.self) { hex in
                                let color = Color(hex: hex) ?? accentColor
                                let selected = selectedHex.uppercased() == hex.uppercased()
                                Button {
                                    selectedHex = hex
                                } label: {
                                    Circle()
                                        .fill(color)
                                        .frame(width: 30, height: 30)
                                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.25), lineWidth: 0.7))
                                        .overlay {
                                            if selected {
                                                Circle().strokeBorder(Color.primary.opacity(0.78), lineWidth: 2.3)
                                                    .padding(-4)
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(SpringCapsuleStyle(shape: Circle(), pressedScale: 0.92))
                                .accessibilityLabel(l10n.taskChooseColor)
                                .accessibilityAddTraits(selected ? .isSelected : [])
                            }
                        }
                    }
                    .padding(16)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(l10n.taskSetDueDate, isOn: $hasDueDate)
                            .font(.subheadline.weight(.medium))
                        if hasDueDate {
                            DatePicker(l10n.taskDueDate, selection: $dueDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                        }
                    }
                    .padding(16)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 22)
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 28)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .background(Color.clear)
            .scrollDisabled(isDraggingWheel)
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(task == nil ? l10n.taskCreateTitle : l10n.taskEditTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.save) { saveTask() }
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if task == nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        titleFocused = true
                    }
                }
            }
            .compatHapticSelection(mode)
            .compatHapticSelection(priority)
            .compatHapticSelection(cognitiveLoad)
            .compatHapticSelection(selectedHex)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func saveTask() {
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedTitle.isEmpty else { return }
        let cleanedCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let saved = FocusTask(
            id: task?.id ?? UUID(),
            title: cleanedTitle,
            category: cleanedCategory,
            priority: priority,
            estimatedMinutes: durationMinutes,
            dueDate: hasDueDate ? dueDate : nil,
            isCompleted: task?.isCompleted ?? false,
            createdAt: task?.createdAt ?? Date(),
            mode: mode,
            cognitiveLoad: cognitiveLoad,
            colorHex: selectedHex
        )
        onSave(saved)
        dismiss()
    }
}
