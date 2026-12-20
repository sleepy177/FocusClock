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
                            Text("新建任务")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text("设置专注模式、时长和任务属性")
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
                        Text("还没有进行中的任务")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("创建任务后，点击任务即可将它带入专注计时。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(22)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 20)
                } else {
                    sectionHeader("进行中", count: activeTasks.count)
                    ForEach(activeTasks) { task in
                        taskRow(task)
                    }
                }

                if !completedTasks.isEmpty {
                    sectionHeader("已完成", count: completedTasks.count)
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
        Button {
            guard !task.isCompleted else { return }
            onSelect(task)
        } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(Color(hex: task.colorHex) ?? accentColor)
                    .frame(width: 5, height: 42)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 7) {
                        Text(task.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .strikethrough(task.isCompleted)
                        Spacer(minLength: 4)
                        if task.priority == .high {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                    HStack(spacing: 6) {
                        if !task.category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(task.category)
                            Text("·")
                        }
                        Text(task.priority.title + "优先级")
                        Text("·")
                        Text(l10n.formatMinutes(task.estimatedMinutes))
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Text(l10n.modeLabel(task.mode))
                        Text("·")
                        Text(l10n.cognitiveLoadName(task.cognitiveLoad))
                        if let dueDate = task.dueDate {
                            Text("·")
                            Text("\(l10n.dueDatePrefix) \(dueDate.formatted(.dateTime.year().month(.abbreviated).day().locale(Locale(identifier: l10n.lang.localeIdentifier))))")
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
                if !task.isCompleted {
                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accentColor)
                        .padding(.leading, 2)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 18, interactive: !task.isCompleted)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(task.isCompleted ? "重新打开任务" : "标记完成", systemImage: task.isCompleted ? "arrow.uturn.backward" : "checkmark") {
                if let index = tasks.firstIndex(where: { $0.id == task.id }) {
                    tasks[index].isCompleted.toggle()
                }
            }
            Button("编辑任务", systemImage: "pencil") {
                editorRoute = TaskEditorRoute(task: task)
            }
            Button("删除任务", systemImage: "trash", role: .destructive) {
                tasks.removeAll { $0.id == task.id }
            }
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
                        Text("任务内容")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        TextField("任务名称", text: $title)
                            .font(.body)
                            .focused($titleFocused)
                            .submitLabel(.next)
                            .textInputAutocapitalization(.sentences)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.primary.opacity(0.06)))
                        Text("写下这次准备完成的具体事项，方便之后把专注记录归到对应任务。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        TextField("类别（例如：数学、工作、阅读）", text: $category)
                            .font(.subheadline)
                            .textInputAutocapitalization(.never)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.primary.opacity(0.06)))
                        Text("类别会作为任务类型数据，供助手理解你的任务内容，并用于后续专注表现与时间分配分析；不填写也可以。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("模式与时长")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Picker("计时模式", selection: $mode) {
                            ForEach(ClockMode.allCases) { item in
                                Text(l10n.modeLabel(item)).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)

                        HStack {
                            Text(mode == .countdown ? "计划专注时长" : "目标参考时长")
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
                            Stepper("时长：\(durationMinutes) 分钟", value: Binding(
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
                        Text("任务属性")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        VStack(alignment: .leading, spacing: 7) {
                            Text("优先级").font(.caption).foregroundStyle(.secondary)
                            Picker("优先级", selection: $priority) {
                                ForEach(FocusTaskPriority.allCases) { item in
                                    Text(item.title).tag(item)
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
                            Text("用于记录任务本身的思考强度，帮助助手分析不同负荷下的专注表现。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(16)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("任务颜色")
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
                                .accessibilityLabel("选择任务颜色")
                                .accessibilityAddTraits(selected ? .isSelected : [])
                            }
                        }
                    }
                    .padding(16)
                    .adaptiveRoundedSurface(useLiquidGlass: useLiquidGlass, colorScheme: colorScheme, cornerRadius: 22)

                    VStack(alignment: .leading, spacing: 12) {
                        Toggle("设置截止日期", isOn: $hasDueDate)
                            .font(.subheadline.weight(.medium))
                        if hasDueDate {
                            DatePicker("截止日期", selection: $dueDate, displayedComponents: .date)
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
            .navigationTitle(task == nil ? "新建任务" : "编辑任务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveTask() }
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
