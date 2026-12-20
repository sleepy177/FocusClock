import SwiftUI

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

    init(id: UUID = UUID(), title: String, category: String = "其他", priority: FocusTaskPriority = .normal, estimatedMinutes: Int = 25, dueDate: Date? = nil, isCompleted: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.category = category
        self.priority = priority
        self.estimatedMinutes = min(720, max(1, estimatedMinutes))
        self.dueDate = dueDate
        self.isCompleted = isCompleted
        self.createdAt = createdAt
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
    @Binding var presets: [CustomTimerPreset]
    let l10n: L10n
    let accentColor: Color
    let onSelect: (FocusTask) -> Void
    let onApplyPreset: (CustomTimerPreset) -> Void
    let onCreatePreset: () -> Void
    let onEditPreset: (CustomTimerPreset) -> Void
    let onDeletePreset: (CustomTimerPreset) -> Void
    @State private var editorRoute: TaskEditorRoute?

    private var activeTasks: [FocusTask] { tasks.filter { !$0.isCompleted } }
    private var completedTasks: [FocusTask] { tasks.filter { $0.isCompleted } }

    var body: some View {
        List {
            Section {
                Button {
                    editorRoute = TaskEditorRoute(task: nil)
                } label: {
                    Label("新建任务", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.tint)
                }
            }

            if activeTasks.isEmpty {
                ContentUnavailableView("还没有任务", systemImage: "checklist", description: Text("创建一个任务，然后在计时页面选择它开始专注。"))
            } else {
                Section("进行中") {
                    ForEach(activeTasks) { task in
                        taskRow(task)
                    }
                }
            }

            Section {
                if presets.isEmpty {
                    Text("还没有自定义时长")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(presets) { preset in
                        Button {
                            onApplyPreset(preset)
                        } label: {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(Color(hex: preset.colorHex) ?? accentColor)
                                    .frame(width: 10, height: 10)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(preset.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("\(l10n.modeLabel(preset.mode)) · \(l10n.formatMinutes(preset.durationMinutes)) · \(l10n.cognitiveLoadName(preset.cognitiveLoad))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(accentColor)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) { onDeletePreset(preset) } label: {
                                Label("删除", systemImage: "trash")
                            }
                            Button { onEditPreset(preset) } label: {
                                Label("编辑", systemImage: "pencil")
                            }
                            .tint(accentColor)
                        }
                    }
                }
            } header: {
                HStack {
                    Text(l10n.customPresetsSection)
                    Spacer()
                    Button(action: onCreatePreset) {
                        Label("添加时长", systemImage: "plus")
                            .font(.caption.weight(.semibold))
                    }
                    .textCase(nil)
                }
            }

            if !completedTasks.isEmpty {
                Section("已完成") {
                    ForEach(completedTasks) { task in
                        taskRow(task)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.clear)
        .sheet(item: $editorRoute) { route in
            TaskEditorSheet(task: route.task) { saved in
                if let index = tasks.firstIndex(where: { $0.id == saved.id }) {
                    tasks[index] = saved
                } else {
                    tasks.insert(saved, at: 0)
                }
            }
        }
    }

    private func taskRow(_ task: FocusTask) -> some View {
        Button { onSelect(task) } label: {
            HStack(spacing: 12) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(task.isCompleted ? Color.green : Color.secondary)
                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                        .strikethrough(task.isCompleted)
                    HStack(spacing: 8) {
                        Text(task.category)
                        Text("·")
                        Text(task.priority.title + "优先级")
                        Text("·")
                        Text("预计 \(task.estimatedMinutes) 分钟")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    if let dueDate = task.dueDate {
                        Text("截止：\(dueDate.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "play.circle")
                    .foregroundStyle(.tint)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(task.isCompleted ? "重新打开任务" : "标记完成", systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark") {
                if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                    tasks[index].isCompleted.toggle()
                }
            }
            Button("编辑任务", systemImage: "pencil") { editorRoute = TaskEditorRoute(task: task) }
            Button("删除任务", systemImage: "trash", role: .destructive) {
                tasks.removeAll { $0.id == task.id }
            }
        }
    }
}

private struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let task: FocusTask?
    let onSave: (FocusTask) -> Void
    @State private var title: String
    @State private var category: String
    @State private var priority: FocusTaskPriority
    @State private var estimatedMinutes: Int
    @State private var hasDueDate: Bool
    @State private var dueDate: Date

    init(task: FocusTask?, onSave: @escaping (FocusTask) -> Void) {
        self.task = task
        self.onSave = onSave
        _title = State(initialValue: task?.title ?? "")
        _category = State(initialValue: task?.category ?? "其他")
        _priority = State(initialValue: task?.priority ?? .normal)
        _estimatedMinutes = State(initialValue: task?.estimatedMinutes ?? 25)
        _hasDueDate = State(initialValue: task?.dueDate != nil)
        _dueDate = State(initialValue: task?.dueDate ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("任务内容") {
                    TextField("任务名称", text: $title)
                    TextField("类别（学习、工作、阅读等）", text: $category)
                    Picker("优先级", selection: $priority) {
                        ForEach(FocusTaskPriority.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                }
                Section("计划") {
                    Stepper("预计时长：\(estimatedMinutes) 分钟", value: $estimatedMinutes, in: 1...720, step: 5)
                    Toggle("设置截止日期", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("截止日期", selection: $dueDate, displayedComponents: .date)
                    }
                }
            }
            .navigationTitle(task == nil ? "新建任务" : "编辑任务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleanedTitle.isEmpty else { return }
                        let cleanedCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
                        let saved = FocusTask(
                            id: task?.id ?? UUID(),
                            title: cleanedTitle,
                            category: cleanedCategory.isEmpty ? "其他" : cleanedCategory,
                            priority: priority,
                            estimatedMinutes: estimatedMinutes,
                            dueDate: hasDueDate ? dueDate : nil,
                            isCompleted: task?.isCompleted ?? false,
                            createdAt: task?.createdAt ?? Date()
                        )
                        onSave(saved)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
