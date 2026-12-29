import SwiftUI


extension L10n {
    var taskCreateTitle: String { taskText("新建任务", "New Task", "새 작업", "新しいタスク", "Новая задача") }
}

private extension L10n {
    var taskBoardSubtitle: String { taskText("设置专注模式、时长和任务属性", "Set focus mode, duration, and task details", "집중 모드, 시간 및 작업 속성 설정", "集中モード、時間、タスク属性を設定", "Настройте режим, длительность и параметры задачи") }
    var taskEmptyTitle: String { taskText("还没有进行中的任务", "No active tasks", "진행 중인 작업이 없습니다", "進行中のタスクはありません", "Нет активных задач") }
    var taskStorageUnavailable: String { taskText("暂时无法读取任务", "Tasks temporarily unavailable", "작업을 일시적으로 읽을 수 없습니다", "タスクを一時的に読み込めません", "Задачи временно недоступны") }
    var taskSaveFailed: String { taskText("任务尚未保存", "Task not saved yet", "작업이 아직 저장되지 않았습니다", "タスクはまだ保存されていません", "Задача ещё не сохранена") }
    var taskSaveFailedMessage: String { taskText("当前填写内容仍在，原有任务不会被覆盖。你可以重试。", "Your draft and existing tasks are kept. You can retry.", "작성 중인 내용과 기존 작업은 유지됩니다. 다시 시도할 수 있습니다.", "入力内容と既存のタスクは保持されています。再試行できます。", "Черновик и существующие задачи сохранены. Можно повторить попытку.") }
    var taskEmptyHint: String { taskText("创建任务后，点击任务即可将它带入专注计时。", "Create a task, then tap it to use it in the focus timer.", "작업을 만든 뒤 탭하면 집중 타이머에 연결됩니다.", "タスクを作成してタップすると集中タイマーに設定できます。", "Создайте задачу и нажмите на неё, чтобы связать с таймером.") }
    var taskActive: String { taskText("进行中", "Active", "진행 중", "進行中", "Активные") }
    var taskCompleted: String { taskText("已完成", "Completed", "완료", "完了", "Завершённые") }
    var taskMarkComplete: String { taskText("标记完成", "Mark complete", "완료로 표시", "完了にする", "Отметить выполненной") }
    var taskReopen: String { taskText("恢复任务", "Reopen task", "작업 다시 열기", "タスクを再開", "Возобновить задачу") }
    var taskContent: String { taskText("任务内容", "Task Details", "작업 내용", "タスク内容", "Описание задачи") }
    var taskNamePlaceholder: String { taskText("任务名称", "Task name", "작업 이름", "タスク名", "Название задачи") }
    var taskDescriptionHint: String { taskText("写下这次准备完成的具体事项，方便之后把专注记录归到对应任务。", "Describe what you plan to complete so focus sessions can be linked to this task.", "완료할 구체적인 내용을 적어 집중 기록을 이 작업에 연결하세요.", "取り組む内容を入力すると、集中記録をこのタスクに関連付けられます。", "Опишите задачу, чтобы связывать с ней сеансы фокусировки.") }
    var taskCategoryPlaceholder: String { taskText("类别（例如：数学、工作、阅读）", "Category (e.g. study, work, reading)", "분류 (예: 공부, 업무, 독서)", "カテゴリ（例：勉強、仕事、読書）", "Категория (например, учёба, работа, чтение)") }
    var taskCategoryHint: String { taskText("类别是可选的本地任务标签，方便你整理任务和回顾记录。", "An optional task label, stored locally to help you organize tasks and review your records.", "선택 사항인 작업 라벨로, 기기에서 작업을 정리하고 기록을 돌아보는 데 사용됩니다.", "任意のタスクラベルです。端末内でタスクを整理し、記録を振り返るために使います。", "Необязательная метка задачи, которая хранится на устройстве и помогает упорядочивать задачи и просматривать записи.") }
    var taskModeDuration: String { taskText("模式与时长", "Mode & Duration", "모드 및 시간", "モードと時間", "Режим и длительность") }
    var taskTimerMode: String { taskText("计时模式", "Timer Mode", "타이머 모드", "タイマーモード", "Режим таймера") }
    var taskPlannedDuration: String { taskText("计划专注时长", "Planned Focus Duration", "계획 집중 시간", "予定集中時間", "Планируемое время фокуса") }
    var taskTargetDuration: String { taskText("目标参考时长", "Target Duration", "목표 시간", "目標時間", "Целевое время") }
    var taskProperties: String { taskText("任务属性", "Task Properties", "작업 속성", "タスク属性", "Параметры задачи") }
    var taskPriority: String { taskText("优先级", "Priority", "우선순위", "優先度", "Приоритет") }
    var taskCognitiveLoadHint: String { taskText("记录你对任务思考强度的主观判断，供自己回顾；目前不会发送给沐芽 AI。", "Records your own estimate of task cognitive demand for later review; it is not sent to Mori AI.", "작업의 인지적 부담에 대한 본인의 판단을 기록해 나중에 확인합니다. Mori AI로 전송되지 않습니다.", "タスクの思考負荷に関する自己評価を記録し、後から振り返るために使います。Mori AIには送信されません。", "Сохраняет вашу оценку когнитивной нагрузки для последующего просмотра. Данные не отправляются Mori AI.") }
    var taskColor: String { taskText("任务颜色", "Task Color", "작업 색상", "タスクの色", "Цвет задачи") }
    var taskChooseColor: String { taskText("选择任务颜色", "Choose task color", "작업 색상 선택", "タスクの色を選択", "Выбрать цвет задачи") }
    var taskSetDueDate: String { taskText("设置截止日期", "Set Due Date", "마감일 설정", "期限を設定", "Установить срок") }
    var taskDueDate: String { taskText("截止日期", "Due Date", "마감일", "期限", "Срок") }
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
    init(task: FocusTask? = nil) { self.task = task }
}

struct TaskBoardView: View {
    let tasks: [FocusTask]
    let storageReady: Bool
    let onRetryStorage: () -> Void
    let onSaveTask: (FocusTask, Bool) -> Bool
    let onSetCompleted: (UUID, Bool) -> Bool
    let onDeleteTask: (UUID) -> Bool
    let l10n: L10n
    let accentColor: Color
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let onSelect: (FocusTask) -> Void
    @Binding var createRequested: Bool
    let ownsPage: Bool
    let contentMaxWidth: CGFloat
    let rowAvailableWidth: CGFloat
    @Environment(\.dynamicTypeSize) private var taskTextSize
    @State private var editorRoute: TaskEditorRoute?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var taskEditorNamespace

    private var activeTasks: [FocusTask] { tasks.filter { !$0.isCompleted } }
    private var completedTasks: [FocusTask] { tasks.filter { $0.isCompleted } }

    var body: some View {
        List {
            Section {
                Button {
                    editorRoute = TaskEditorRoute(task: nil)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(focusReadableAccent(for: accentColor, colorScheme: colorScheme))
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(accentColor.opacity(0.14)))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(l10n.taskCreateTitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        // Plus and the actual title already identify the
                        // singular create action; no second arrow is needed.
                        Spacer()
                    }
                    .padding(16)
                    .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 20, interactive: true)
                }
                .buttonStyle(.plain)
                .focusSurfacePulse(accent: accentColor, cornerRadius: 20)
                .focusNavigationSource("task-create", in: taskEditorNamespace, enabled: !reduceMotion, cornerRadius: 20)
                .accessibilityIdentifier("task.new")
                .disabled(!storageReady)
                .focusListCell()
            }
            if !storageReady {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.system(size: 24))
                            .foregroundStyle(.secondary)
                        Text(l10n.taskStorageUnavailable)
                            .font(.subheadline.weight(.semibold))
                        Button(l10n.recordStorageRetry, action: onRetryStorage)
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                            .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .focusContentSurface(colorScheme: colorScheme, cornerRadius: 20)
                    .focusListCell()
                }
            } else if activeTasks.isEmpty {
                Section {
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
                    .focusContentSurface(colorScheme: colorScheme, cornerRadius: 20)
                    .focusListCell()
                }
            } else {
                Section {
                    sectionHeader(l10n.taskActive, count: activeTasks.count)
                        .focusListCell()
                }
                ForEach(activeTasks) { task in
                    Section { taskRow(task) }
                }
            }

            if storageReady && !completedTasks.isEmpty {
                Section {
                    sectionHeader(l10n.taskCompleted, count: completedTasks.count)
                        .focusListCell()
                }
                ForEach(completedTasks) { task in
                    Section { taskRow(task) }
                }
            }
        }
        .focusCardList(maxWidth: contentMaxWidth)
        .focusMainScrollMargins()
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { openRequestedEditor() }
        .onChange(of: createRequested) { _, _ in openRequestedEditor() }
        .onChange(of: storageReady) { _, ready in if ready { openRequestedEditor() } }
        .onChange(of: ownsPage) { _, active in
            if active { openRequestedEditor() }
        }
        .sheet(item: $editorRoute) { route in
            TaskEditorSheet(
                l10n: l10n,
                accentColor: accentColor,
                useLiquidGlass: useLiquidGlass,
                colorScheme: colorScheme,
                task: route.task
            ) { saved in
                onSaveTask(saved, route.task != nil)
            }
            .focusExteriorScrollEdgesOnly()
            .focusNavigationDestination("task-create", in: taskEditorNamespace, enabled: route.task == nil && !reduceMotion)
        }
    }

    private func openRequestedEditor() {
        // Old wave layers may still be visible but must never consume the
        // shared command before the current Tasks page mounts.
        guard ownsPage && createRequested, storageReady else { return }
        createRequested = false
        editorRoute = TaskEditorRoute()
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
        let locale = Locale(identifier: l10n.lang.localeIdentifier)
        let category = task.category.trimmingCharacters(in: .whitespacesAndNewlines)
        let due = task.dueDate.map { l10n.dueDatePrefix + " " + $0.formatted(.dateTime.year().month(.abbreviated).day().locale(locale)) }
        let details = [due ?? "", category].filter { !$0.isEmpty }.joined(separator: " · ")
        let stacked = rowAvailableWidth < 250 || taskTextSize.isAccessibilitySize
        let summaryLayout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        let titleLayout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 7))
        let rowLabel = [task.title, task.isCompleted ? l10n.taskCompleted : "", category, due ?? "",
                        task.priority == .normal ? "" : l10n.priorityName(task.priority),
                        l10n.modeLabel(task.mode), l10n.formatMinutes(task.estimatedMinutes)]
            .filter { !$0.isEmpty }.joined(separator: ", ")
        return NativeSwipeRow(
            rowKey: "task_\(task.id.uuidString)",
            rowAccessibilityLabel: rowLabel,
            privacyAccessibilityLabel: l10n.taskContent,
            useLiquidGlass: useLiquidGlass,
            colorScheme: colorScheme,
            l10n: l10n,
            onTapCard: task.isCompleted ? nil : { onSelect(task) },
            onComplete: task.isCompleted ? nil : {
                withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.82)) {
                    _ = onSetCompleted(task.id, true)
                }
            },
            onEdit: {
                editorRoute = TaskEditorRoute(task: task)
            },
            completeTitle: l10n.taskMarkComplete,
            onConfirmDelete: { onDeleteTask(task.id) }
        ) {
            HStack(spacing: 8) {
                HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(Color(hex: task.colorHex) ?? accentColor)
                            .frame(width: 4, height: 38)

                        summaryLayout {
                        VStack(alignment: .leading, spacing: 6) {
                            titleLayout {
                                Text(task.title)
                                    .privacySensitive()
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(stacked ? nil : 1)
                                    .strikethrough(task.isCompleted)
                                    .layoutPriority(1)

                                if task.priority != .normal {
                                    Text(l10n.priorityName(task.priority))
                                        .privacySensitive()
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(task.priority == .high ? focusReadableAccent(for: .orange, colorScheme: colorScheme) : Color.secondary)
                                        .lineLimit(stacked ? nil : 1)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(task.priority == .high ? Color.orange.opacity(0.12) : Color.primary.opacity(0.06)))
                                }

                                if !stacked { Spacer(minLength: 4) }
                            }

                            if !details.isEmpty {
                                Text(details)
                                    .privacySensitive()
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(stacked ? nil : 1)
                            }
                        }
                        // Like a notification timestamp, this remains visible as
                        // the leading portion travels off the screen.
                        Text(l10n.formatMinutes(task.estimatedMinutes))
                            .privacySensitive()
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .layoutPriority(1)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct TaskColorSwatch: View {
    let hex: String
    let isSelected: Bool
    let accentColor: Color
    let accessibilityLabel: String
    let onSelect: () -> Void

    private var swatchColor: Color {
        Color(hex: hex) ?? accentColor
    }

    var body: some View {
        Button(action: onSelect) {
            Circle()
                .fill(swatchColor)
                .frame(width: 30, height: 30)
                .overlay {
                    Circle().strokeBorder(Color.primary.opacity(0.25), lineWidth: 0.7)
                }
                .overlay {
                    Circle()
                        .strokeBorder(
                            isSelected ? Color.primary.opacity(0.78) : Color.clear,
                            lineWidth: isSelected ? 2.3 : 0
                        )
                        .padding(-4)
                }
                .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(SpringCapsuleStyle(shape: Circle(), pressedScale: 0.92))
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var editorViewportWidth: CGFloat = 620
    private enum EditorField: Hashable { case title, category }
    @FocusState private var editorFocus: EditorField?

    let l10n: L10n
    let accentColor: Color
    let useLiquidGlass: Bool
    let colorScheme: ColorScheme
    let onSave: (FocusTask) -> Bool
    private let existingTask: FocusTask?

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
    @State private var saveFailed = false

    private let colorOptions = ["#0A84FF", "#30B0C7", "#34C759", "#AF52DE", "#FF9500", "#FF375F"]
    private var durationMinutes: Int { min(720, max(1, wheelHours * 60 + wheelMinutes)) }
    private var selectedColor: Color { Color(hex: selectedHex) ?? accentColor }
    private var compactEditor: Bool {
        FocusCompactGeometry.compactControls(width: max(0, min(620, editorViewportWidth) - 68),
            accessibilityText: textSize.isAccessibilitySize, minimum: 220)
    }
    private var editorWheelLayout: AnyLayout {
        compactEditor ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))
    }
    @ViewBuilder private func editorPicker<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if compactEditor { content().pickerStyle(.menu) }
        else { content().pickerStyle(.segmented) }
    }
    private func accessibleColorName(for hex: String) -> String {
        guard let color = ColorSwatchOption.themes.first(where: { $0.hex.uppercased() == hex.uppercased() }) else { return hex }
        return l10n.swatchName(color.id, fallback: color.name)
    }

    init(
        l10n: L10n,
        accentColor: Color,
        useLiquidGlass: Bool,
        colorScheme: ColorScheme,
        task: FocusTask? = nil,
        onSave: @escaping (FocusTask) -> Bool
    ) {
        self.l10n = l10n
        self.accentColor = accentColor
        self.useLiquidGlass = useLiquidGlass
        self.colorScheme = colorScheme
        self.onSave = onSave
        self.existingTask = task

        let minutes = task?.estimatedMinutes ?? 25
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

    private var editorSwatches: some View {
        ForEach(colorOptions, id: \.self) { hex in
            TaskColorSwatch(hex: hex, isSelected: selectedHex.uppercased() == hex.uppercased(),
                accentColor: accentColor, accessibilityLabel: accessibleColorName(for: hex)) {
                selectedHex = hex
            }
        }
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
                            .privacySensitive()
                            .textFieldStyle(.plain)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .tint(accentColor)
                            .focused($editorFocus, equals: .title)
                            .onSubmit { editorFocus = .category }
                            .accessibilityIdentifier("task.editor.title")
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
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .focusFieldOutline(editorFocus == .title, accent: accentColor, cornerRadius: 13)
                        TextField(l10n.taskCategoryPlaceholder, text: $category)
                            .privacySensitive()
                            .focused($editorFocus, equals: .category)
                            .submitLabel(.done)
                            .onSubmit { editorFocus = nil }
                            .accessibilityIdentifier("task.editor.category")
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
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .focusFieldOutline(editorFocus == .category, accent: accentColor, cornerRadius: 13)
                    }
                    .padding(16)
                    .focusContentSurface(colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.taskModeDuration)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        editorPicker {
                            Picker(l10n.taskTimerMode, selection: $mode) {
                                ForEach(ClockMode.allCases) { item in
                                    Text(l10n.modeLabel(item)).tag(item)
                                }
                            }
                        }

                        let durationLayout = compactEditor
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
                        durationLayout {
                            Text(mode == .countdown ? l10n.taskPlannedDuration : l10n.taskTargetDuration)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if !compactEditor { Spacer() }
                            Text(l10n.formatMinutes(durationMinutes))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(focusReadableAccent(for: selectedColor, colorScheme: colorScheme))
                        }

                        editorWheelLayout {
#if canImport(UIKit)
                            LiveScrollWheel(range: 0...12, unit: l10n.hourUnitShort, accessibilityTitle: l10n.timerHoursLabel,
                                selection: $wheelHours, isDragging: $isDraggingWheel) { newHour in
                                if newHour == 12 && wheelMinutes > 0 {
                                    wheelMinutes = 0
                                } else if newHour == 0 && wheelMinutes == 0 {
                                    wheelMinutes = 1
                                }
                            }
                            LiveScrollWheel(range: 0...59, unit: l10n.minuteUnitShort, accessibilityTitle: l10n.timerMinutesLabel,
                                selection: $wheelMinutes, isDragging: $isDraggingWheel) { newMinute in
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
                    .focusContentSurface(colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.taskProperties)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        VStack(alignment: .leading, spacing: 7) {
                            Text(l10n.taskPriority).font(.caption).foregroundStyle(.secondary)
                            editorPicker {
                                Picker(l10n.taskPriority, selection: $priority) {
                                    ForEach(FocusTaskPriority.allCases) { item in
                                        Text(l10n.priorityName(item)).tag(item)
                                    }
                                }
                            }
                        }
                        VStack(alignment: .leading, spacing: 7) {
                            Text(l10n.cognitiveLoadLabel).font(.caption).foregroundStyle(.secondary)
                            editorPicker {
                                Picker(l10n.cognitiveLoadLabel, selection: $cognitiveLoad) {
                                    ForEach(CognitiveLoad.allCases) { item in
                                        Text(l10n.cognitiveLoadName(item)).tag(item)
                                    }
                                }
                            }
                            Text(l10n.taskCognitiveLoadHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(16)
                    .focusContentSurface(colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(l10n.taskColor)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 0) { editorSwatches }
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 0)], spacing: 0) {
                                editorSwatches
                            }
                        }
                    }
                    .padding(16)
                    .focusContentSurface(colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(l10n.taskSetDueDate, isOn: $hasDueDate)
                            .font(.subheadline.weight(.medium))
                        if hasDueDate {
                            DatePicker(l10n.taskDueDate, selection: $dueDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                        }
                    }
                    .padding(16)
                    .focusContentSurface(colorScheme: colorScheme, cornerRadius: 22)
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 28)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .background(Color.clear)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { editorViewportWidth = $0 }
            .scrollDisabled(isDraggingWheel)
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(existingTask == nil ? l10n.taskCreateTitle : l10n.taskEditAction)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancel) { dismiss() }
                        .accessibilityIdentifier("task.editor.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.save) { saveTask() }
                        .accessibilityIdentifier("task.editor.save")
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    if editorFocus == nil { editorFocus = .title }
                }
            }
            .compatHapticSelection(mode)
            .compatHapticSelection(priority)
            .compatHapticSelection(cognitiveLoad)
            .compatHapticSelection(selectedHex)
        }
        .alert(l10n.taskSaveFailed, isPresented: $saveFailed) {
            Button(l10n.recordStorageRetry) { saveTask() }
            Button(l10n.cancel, role: .cancel) {}
        } message: { Text(l10n.taskSaveFailedMessage) }
        .tint(accentColor)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func saveTask() {
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedTitle.isEmpty else { return }
        let cleanedCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let saved = FocusTask(
            id: existingTask?.id ?? UUID(),
            title: cleanedTitle,
            category: cleanedCategory,
            priority: priority,
            estimatedMinutes: durationMinutes,
            dueDate: hasDueDate ? dueDate : nil,
            isCompleted: existingTask?.isCompleted ?? false,
            createdAt: existingTask?.createdAt ?? Date(),
            mode: mode,
            cognitiveLoad: cognitiveLoad,
            colorHex: selectedHex
        )
        guard onSave(saved) else {
            saveFailed = true
            return
        }
        dismiss()
    }
}
