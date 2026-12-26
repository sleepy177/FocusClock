import Foundation
import CoreML

enum MoriOfflineIntent: String, Codable, Hashable {
    case start, distraction, planning, review, outside
    case breakTime = "break"
}

struct MoriOfflineContext: Equatable {
    let sessionCount: Int
    let totalMinutes: Int
    let interruptions: Int
    let pendingTasks: Int
    // Earlier records may not have an interruption flag. Unknown is not
    // equivalent to completing a session without interruption.
    var knownInterruptionSessions: Int? = nil

    static func isObservedSession(completedAt: Date, durationSeconds: Int, now: Date) -> Bool {
        let age = now.timeIntervalSince(completedAt)
        return durationSeconds > 0 && age.isFinite && age >= 0
    }

    static func isRecentSession(completedAt: Date, durationSeconds: Int, now: Date) -> Bool {
        isObservedSession(completedAt: completedAt, durationSeconds: durationSeconds, now: now)
            && now.timeIntervalSince(completedAt) <= 7 * 24 * 60 * 60
    }

    var nextMinutes: Int {
        guard sessionCount > 0 else { return 15 }
        let known = min(sessionCount, max(0, knownInterruptionSessions ?? sessionCount))
        if known > 0 {
            let interruptionRate = Double(min(known, max(0, interruptions))) / Double(known)
            if interruptionRate >= 0.5 { return 10 }
            if interruptionRate >= 0.25 { return 15 }
        }
        let average = totalMinutes / max(1, sessionCount)
        return min(40, max(15, (average / 5) * 5))
    }
}

/// BERT basic tokenizer + WordPiece. No network calls or text persistence.
struct MoriWordPiece {
    let vocab: [String: Int]
    static let length = 96

    struct Encoding {
        let ids: [Int32]
        let mask: [Int32]
        /// 96 includes CLS and SEP. An identical padded prefix does not
        /// mean the model has seen the rest of the user's real question.
        let exceedsContext: Bool
    }

    private static func isHan(_ scalar: Unicode.Scalar) -> Bool {
        let v = scalar.value
        return (0x3400...0x4DBF).contains(v) || (0x4E00...0x9FFF).contains(v) ||
            (0x20000...0x2FA1F).contains(v) || (0xF900...0xFAFF).contains(v)
    }

    static func language(_ text: String) -> String? {
        if text.unicodeScalars.contains(where: { (0x3040...0x30FF).contains($0.value) || (0xAC00...0xD7AF).contains($0.value) || (0x0400...0x052F).contains($0.value) }) { return nil }
        if text.unicodeScalars.contains(where: isHan) { return "zh" }
        return text.unicodeScalars.contains(where: { (65...90).contains($0.value) || (97...122).contains($0.value) }) ? "en" : nil
    }

    func encode(_ text: String) -> Encoding {
        let unknown = vocab["[UNK]"] ?? 100
        let normalized = text.lowercased().decomposedStringWithCanonicalMapping
        var words: [String] = []
        var current = ""
        func flush() {
            if !current.isEmpty { words.append(current); current = "" }
        }
        for s in normalized.unicodeScalars {
            if s.properties.generalCategory == .nonspacingMark || s.value == 0xFFFD || s.value == 0 { continue }
            if CharacterSet.whitespacesAndNewlines.contains(s) { flush(); continue }
            if CharacterSet.controlCharacters.contains(s) { continue }
            let v = s.value
            let asciiPunctuation = (33...47).contains(v) || (58...64).contains(v) ||
                (91...96).contains(v) || (123...126).contains(v)
            if Self.isHan(s) || asciiPunctuation || CharacterSet.punctuationCharacters.contains(s) {
                flush(); words.append(String(s))
            } else { current.unicodeScalars.append(s) }
        }
        flush()
        var tokens = [vocab["[CLS]"] ?? 101]
        var exceedsContext = false
        for word in words {
            // Preserve the exact old BERT prefix for calibration, but
            // distinguish an exact 94-content-token fit from a truncated
            // 95th word or a multi-piece word crossing the final slot.
            let available = Self.length - 1 - tokens.count
            if available == 0 {
                exceedsContext = true
                break
            }
            let chars = Array(word.unicodeScalars)
            if chars.count > 100 {
                // BERT maps an overlength word to a single UNK. The
                // encoder cannot actually read that entire fragment.
                tokens.append(unknown)
                exceedsContext = true
                continue
            }
            var start = 0
            var pieces: [Int] = []
            while start < chars.count {
                var end = chars.count
                var match: Int?
                while end > start {
                    let core = chars[start..<end].map { String($0) }.joined()
                    match = vocab[(start == 0 ? "" : "##") + core]
                    if match != nil { break }
                    end -= 1
                }
                guard let match else { pieces = [unknown]; break }
                pieces.append(match)
                start = end
            }
            if pieces.count > available {
                tokens += pieces.prefix(available)
                exceedsContext = true
                break
            }
            tokens += pieces
        }
        tokens.append(vocab["[SEP]"] ?? 102)
        let count = tokens.count
        tokens += Array(repeating: vocab["[PAD]"] ?? 0, count: Self.length - count)
        return Encoding(ids: tokens.map(Int32.init),
            mask: Array(repeating: Int32(1), count: count) +
                Array(repeating: Int32(0), count: Self.length - count),
            exceedsContext: exceedsContext)
    }
}

/// These honest local limitations follow the chosen app language. Accepted
/// short Chinese/English model inputs retain their existing input-language
/// advice. Neither outcome makes an online request or changes the user's mode.
enum MoriOfflineNotice {
    case unsupportedLanguage, questionTooLong, outOfDomain, outOfDomainFollowUp

    func localized(preferredLanguage: String) -> String {
        let language = String(preferredLanguage.lowercased().prefix(2))
        switch (self, language) {
        case (.unsupportedLanguage, "zh"):
            return "**设备端说明**\n\n本机模型目前只支持中文和英文。你可以换用中文或英文短句询问专注、休息或任务，也可以在隐私设置明确授权必要时联网。不会自动联网或发送消息。"
        case (.unsupportedLanguage, "ko"):
            return "**기기 내 안내**\n\n기기 내 모델은 현재 중국어와 영어만 지원합니다. 집중, 휴식, 작업에 대해 중국어나 영어의 짧은 문장으로 질문할 수 있습니다. 필요한 경우 온라인 도움을 개인정보 설정에서 직접 허용할 수도 있습니다. 자동으로 연결하거나 메시지를 보내지 않습니다."
        case (.unsupportedLanguage, "ja"):
            return "**デバイス内のご案内**\n\nデバイス内モデルが現在対応しているのは中国語と英語です。集中、休憩、タスクについて中国語か英語の短い文で質問できます。必要時のオンライン利用をプライバシー設定から許可することもできます。自動で接続したりメッセージを送信したりすることはありません。"
        case (.unsupportedLanguage, "ru"):
            return "**Обработка на устройстве**\n\nЛокальная модель пока поддерживает только китайский и английский языки. Можно задать короткий вопрос о фокусе, отдыхе или задачах на одном из них либо разрешить необходимую онлайн-помощь в настройках конфиденциальности. Автоматического подключения или отправки сообщений не будет."
        case (.unsupportedLanguage, _):
            return "**On-device information**\n\nThe local model currently supports Chinese and English only. You can ask a short focus, break or task question in either language, or explicitly permit online assistance when necessary in Privacy Settings. I will not send it online automatically."
        case (.questionTooLong, "zh"):
            return "**设备端说明**\n\n这条问题超出本机模型一次能够完整理解的范围。我不会只看开头就给出建议。你可以把问题拆成短句，也可以在隐私设置授权真正需要时联网。不会自动联网或发送消息。"
        case (.questionTooLong, "ko"):
            return "**기기 내 안내**\n\n질문이 기기 내 모델이 한 번에 이해할 수 있는 범위를 넘었습니다. 앞부분만 보고 답하지 않겠습니다. 질문을 짧게 나누거나 필요한 경우 온라인 도움을 개인정보 설정에서 직접 허용할 수도 있습니다. 자동으로 연결하거나 메시지를 보내지 않습니다."
        case (.questionTooLong, "ja"):
            return "**デバイス内のご案内**\n\nこの質問はデバイス内モデルが一度に理解できる範囲を超えています。冒頭だけで判断することはしません。短い質問に分けるか、必要時のオンライン利用をプライバシー設定から許可できます。自動で接続したりメッセージを送信したりすることはありません。"
        case (.questionTooLong, "ru"):
            return "**Обработка на устройстве**\n\nВопрос слишком длинный для полного понимания локальной моделью за один раз. Я не буду отвечать только по его началу. Можно разделить вопрос на короткие части либо разрешить необходимую онлайн-помощь в настройках конфиденциальности. Автоматического подключения или отправки сообщений не будет."
        case (.questionTooLong, _):
            return "**On-device information**\n\nThis question exceeds what the local model can read in full. I will not give advice based only on its beginning. You can split it into shorter questions, or explicitly permit online assistance when necessary in Privacy Settings. I will not send it online automatically."
        case (.outOfDomain, "zh"):
            return "我还不能可靠理解这个问题。可以问「怎样开始专注」「如何安排今天的任务」或「什么时候休息」。如果你想进行更开放的对话，可以在隐私设置授权必要时联网；不会自动发送到联网服务。"
        case (.outOfDomain, "ko"):
            return "이 질문은 아직 정확하게 이해하기 어렵습니다. 집중 시작, 오늘의 작업 계획, 휴식 시간을 구체적으로 질문해 보세요. 더 자유로운 대화는 개인정보 설정에서 필요 시 온라인 도움을 허용할 수 있으며 허용 없이 전송하지 않습니다."
        case (.outOfDomain, "ja"):
            return "この質問にはまだ正確に答えられません。集中の始め方、今日のタスク、休憩時間について具体的に尋ねてください。自由な会話には必要時のオンライン利用をプライバシー設定から許可できます。許可なしに送信しません。"
        case (.outOfDomain, "ru"):
            return "Я пока не могу надёжно ответить на этот вопрос. Можно спросить, как начать фокусироваться, распланировать задачи или сделать перерыв. Для свободной беседы можно разрешить необходимую онлайн-помощь в настройках конфиденциальности; без разрешения отправки не будет."
        case (.outOfDomain, _):
            return "I can't reliably answer that question yet. Try asking how to start focusing, plan today's tasks, or take a break. For a more open conversation, you can explicitly permit online assistance when necessary in Privacy Settings; I will not send it online automatically."
        case (.outOfDomainFollowUp, "zh"):
            return "你现在更需要开始专注、理清任务，还是休息一下？选一件具体的事，我可以在本机给你建议。"
        case (.outOfDomainFollowUp, "ko"):
            return "지금 필요한 건 집중 시작, 작업 정리, 아니면 휴식인가요? 구체적인 한 가지를 말해 주세요."
        case (.outOfDomainFollowUp, "ja"):
            return "今は集中を始めたいですか、タスクを整理したいですか、それとも休みたいですか？具体的な一つを教えてください。"
        case (.outOfDomainFollowUp, "ru"):
            return "Сейчас важнее начать работать, разобрать задачи или немного отдохнуть? Уточните одну конкретную вещь."
        case (.outOfDomainFollowUp, _):
            return "Would you like to start focusing, plan your tasks, or take a break? Tell me one specific thing you need."

        }
    }
}

struct MoriOfflineDecision: Equatable {
    let text: String
    let canAnswerLocally: Bool
}

actor MoriOfflineCoach {
    static let shared = MoriOfflineCoach()
    struct Prototype: Decodable {
        let intent: MoriOfflineIntent
        let embedding: [Float]
    }
    struct Assets: Decodable {
        let vocab: [String: Int]
        let prototypes: [Prototype]
    }
    private struct Loaded {
        let language: String
        let model: MLModel
        let assets: Assets
        let cpuOnly: Bool
    }
    private var loaded: Loaded?
    enum Failure: LocalizedError {
        case missingModel, invalidOutput
        var errorDescription: String? { "设备端模型暂不可用。请重新安装完整版本，或在隐私设置授权必要时联网。 / Local model unavailable. Reinstall the full build or explicitly allow online assistance when needed in Privacy Settings." }
    }

    private func load(_ language: String, requireCPU: Bool = false) throws -> Loaded {
        if let loaded, loaded.language == language, !requireCPU || loaded.cpuOnly { return loaded }
        loaded = nil
        let name = language == "zh" ? "BGEZH" : "BGEEN"
        guard let modelURL = Bundle.main.url(forResource: name, withExtension: "mlmodelc"),
              let assetsURL = Bundle.main.url(forResource: language, withExtension: "json", subdirectory: "CoachAssets")
        else { throw Failure.missingModel }
        let config = MLModelConfiguration()
        #if targetEnvironment(simulator)
        var cpuOnly = true
        #else
        var cpuOnly = requireCPU
        #endif
        config.computeUnits = cpuOnly ? .cpuOnly : .all
        let model: MLModel
        do { model = try MLModel(contentsOf: modelURL, configuration: config) }
        catch {
            guard !cpuOnly else { throw error }
            cpuOnly = true
            config.computeUnits = .cpuOnly
            model = try MLModel(contentsOf: modelURL, configuration: config)
        }
        let assets = try JSONDecoder().decode(Assets.self, from: Data(contentsOf: assetsURL))
        let value = Loaded(language: language, model: model, assets: assets, cpuOnly: cpuOnly)
        loaded = value
        return value
    }

    private func embedding(_ encoded: MoriWordPiece.Encoding, loaded: Loaded) throws -> [Float] {
        try Task.checkCancellation()
        guard !encoded.exceedsContext else { throw Failure.invalidOutput }
        let ids = try MLMultiArray(shape: [1, NSNumber(value: MoriWordPiece.length)], dataType: .int32)
        let mask = try MLMultiArray(shape: [1, NSNumber(value: MoriWordPiece.length)], dataType: .int32)
        for index in 0..<MoriWordPiece.length {
            ids[index] = NSNumber(value: encoded.ids[index])
            mask[index] = NSNumber(value: encoded.mask[index])
        }
        let input = try MLDictionaryFeatureProvider(dictionary: [
            "input_ids": MLFeatureValue(multiArray: ids), "attention_mask": MLFeatureValue(multiArray: mask)])
        let output = try loaded.model.prediction(from: input)
        guard let vector = output.featureValue(for: "embedding")?.multiArrayValue,
              let expected = loaded.assets.prototypes.first?.embedding.count,
              vector.count == expected, expected > 0 else { throw Failure.invalidOutput }
        let values = (0..<vector.count).map { vector[$0].floatValue }
        let norm = sqrt(values.reduce(Float(0)) { $0 + $1 * $1 })
        guard norm.isFinite, norm > 0 else { throw Failure.invalidOutput }
        try Task.checkCancellation()
        return values.map { $0 / norm }
    }

#if DEBUG
    /// CI probes use only fixed bundled calibration phrases. Nothing is
    /// logged from production queries; this entry point is not in Release.
    func calibrationEmbedding(_ question: String, language: String) throws -> [Float] {
        let loaded = try load(language, requireCPU: true)
        let encoded = MoriWordPiece(vocab: loaded.assets.vocab).encode(question)
        return try embedding(encoded, loaded: loaded)
    }
#endif

    private enum Classification {
        case intent(MoriOfflineIntent), exceedsContext
    }

    func classify(_ question: String, language: String) throws -> MoriOfflineIntent {
        switch try classifyCompleteQuestion(question, language: language) {
        case .intent(let intent): return intent
        case .exceedsContext: return .outside
        }
    }

    private func classifyCompleteQuestion(_ question: String, language: String) throws -> Classification {
        try Task.checkCancellation()
        let loaded = try load(language)
        let encoded = MoriWordPiece(vocab: loaded.assets.vocab).encode(question)
        guard !encoded.exceedsContext else { return .exceedsContext }
        let unit: [Float]
        do {
            unit = try embedding(encoded, loaded: loaded)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            // Loading successfully on a GPU/Neural Engine does not guarantee
            // its first prediction succeeds. Retry once on CPU, keeping the
            // exact same model and input local. Never fall back to the network.
            guard !loaded.cpuOnly else { throw error }
            try Task.checkCancellation()
            unit = try embedding(encoded, loaded: load(language, requireCPU: true))
        }
        var scores: [MoriOfflineIntent: Float] = [:]
        for p in loaded.assets.prototypes where p.embedding.count == unit.count {
            let score = zip(p.embedding, unit).reduce(Float(0)) { $0 + $1.0 * $1.1 }
            scores[p.intent] = max(scores[p.intent] ?? -1, score)
        }
        let ranking = scores.sorted { $0.value > $1.value }
        guard let best = ranking.first, best.value >= 0.55, best.key != .outside else { return .intent(.outside) }
        // Abstain rather than invent advice when the model is uncertain.
        if ranking.count > 1 && best.value - ranking[1].value < 0.025 { return .intent(.outside) }
        return .intent(best.key)
    }

    func reply(question: String, context: MoriOfflineContext, preferredLanguage: String,
               previousLocalReply: String? = nil) throws -> String {
        try decision(question: question, context: context, preferredLanguage: preferredLanguage,
                     previousLocalReply: previousLocalReply).text
    }

    /// Actual bilingual local encoders and exact direct responses make a
    /// real answerability decision. A domain refusal is not a generated
    /// response and can never, by itself, authorize a network request.
    func decision(question: String, context: MoriOfflineContext, preferredLanguage: String,
                  previousLocalReply: String? = nil) throws -> MoriOfflineDecision {
        try Task.checkCancellation()
        guard let language = MoriWordPiece.language(question) else {
            return MoriOfflineDecision(text: MoriOfflineNotice.unsupportedLanguage.localized(preferredLanguage: preferredLanguage),
                                       canAnswerLocally: false)
        }
        if let answer = Self.directReply(question, chinese: language == "zh") {
            return MoriOfflineDecision(text: answer, canAnswerLocally: true)
        }
        let result = try classifyCompleteQuestion(question, language: language)
        try Task.checkCancellation()
        switch result {
        case .exceedsContext:
            return MoriOfflineDecision(text: MoriOfflineNotice.questionTooLong.localized(preferredLanguage: preferredLanguage),
                                       canAnswerLocally: false)
        case .intent(let intent):
            if MoriTaskIntent.requestsTaskEditor(question) {
                return MoriOfflineDecision(text: Self.taskEditorAdvice(preferredLanguage: preferredLanguage),
                                           canAnswerLocally: true)
            }
            if intent == .outside {
                let notice: MoriOfflineNotice = Self.repeatedOutside(previousLocalReply) ? .outOfDomainFollowUp : .outOfDomain
                return MoriOfflineDecision(text: notice.localized(preferredLanguage: preferredLanguage),
                                           canAnswerLocally: false)
            }
            return MoriOfflineDecision(text: Self.advice(intent, context: context, chinese: language == "zh"),
                                       canAnswerLocally: true)
        }
    }

    private static func repeatedOutside(_ previous: String?) -> Bool {
        guard let previous else { return false }
        for locale in ["zh", "en", "ko", "ja", "ru"] {
            if previous == MoriOfflineNotice.outOfDomain.localized(preferredLanguage: locale) ||
                previous == MoriOfflineNotice.outOfDomainFollowUp.localized(preferredLanguage: locale) {
                return true
            }
        }
        // Recognize the two exact legacy templates without modifying or
        // deleting any previously stored messages.
        return previous == "**设备端建议**\n\n我在设备端只能帮助安排专注、休息、任务和复盘。这个问题我不能可靠回答；不会自动发送到联网服务。" ||
            previous == "**On-device suggestion**\n\nOffline mode can help with focus, breaks, tasks and reviews only. I cannot reliably answer this question and will not send it online automatically."
    }

    private static func taskEditorAdvice(preferredLanguage: String) -> String {
        switch String(preferredLanguage.lowercased().prefix(2)) {
        case "zh": return "我可以帮你打开新建任务，但现在还没有创建任务。点下方的新建任务，填写名称和专注时长，再由你确认保存。"
        case "ko": return "아래의 작업 만들기를 눌러 이름과 집중 시간을 입력한 뒤 직접 저장하세요. 아직 작업을 만들지 않았습니다."
        case "ja": return "下のタスク作成を開き、名前と集中時間を入力して保存してください。タスクはまだ作成していません。"
        case "ru": return "Откройте создание задачи ниже, укажите название и длительность фокуса, затем самостоятельно сохраните. Задача ещё не создана."
        default: return "Open New Task below, set its name and focus duration, then save it yourself. No task has been created yet."
        }
    }

    static func directReply(_ question: String, chinese: Bool) -> String? {
        let cleaned = question.precomposedStringWithCompatibilityMapping.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        let words = cleaned.split(whereSeparator: { $0.isWhitespace })
        let normalized = words.joined(separator: chinese ? "" : " ")
        let identity = chinese ? ["你是什么模型", "你是什么ai", "你是什么ai模型", "你是谁", "你是哪个模型", "你能做什么", "你用的什么模型", "你是大语言模型吗"]
            : ["what model are you", "who are you", "what can you do", "what ai are you", "what model are you running", "which model are you", "are you a language model"]
        let network = chinese ? ["你能联网吗", "你可以联网吗", "你联网了吗", "你可以上网吗", "怎么切换联网模式"]
            : ["are you online", "can you go online", "can you access the internet", "how do i switch to online mode"]
        let privacy = chinese ? ["你会上传我的消息吗", "你会收集我的数据吗", "我的消息会上传吗", "你能读取我的健康数据吗", "你会读取我的健康数据吗", "你能看我的健康数据吗", "你会上传健康数据吗"]
            : ["do you upload my messages", "do you collect my data", "can you see my health data", "do you read my health data", "do you upload health data"]
        let memory = chinese ? ["你记得我吗", "你能记住我吗", "你有记忆吗", "你记得之前的对话吗"]
            : ["do you remember me", "can you remember me", "do you have memory", "do you remember our conversation"]
        let greetings = chinese ? ["你好", "嗨", "哈喽", "早上好", "晚上好"]
            : ["hi", "hello", "hey", "good morning", "good evening"]
        let thanks = chinese ? ["谢谢", "谢谢你", "感谢", "多谢", "好的谢谢", "谢谢mori"]
            : ["thank you", "thanks", "thanks mori", "thank you mori"]
        let thinking = chinese ? ["为什么没有思考动画", "思考是什么", "你会思考吗", "为什么没有在思考"]
            : ["do you think", "why is there no thinking animation", "what is the thinking state"]
        let checkIn = chinese ? ["测试", "在吗", "你在吗", "能听到吗", "建议一下", "给点建议"]
            : ["test", "are you there", "can you hear me", "any suggestions", "give me advice"]
        let lowMood = chinese ? ["我最近心情不好", "我心情不好", "我最近心情不太好", "我今天很累"]
            : ["i feel down", "i feel sad", "i'm feeling down", "i am tired today"]
        if identity.contains(normalized) {
            return chinese ? "我是 Mori。目前处于设备端模式：用本地中英文 BGE 语义模型理解专注、任务和休息问题，再根据你的近期记录给出建议。我不是通用生成式模型，不会自动上传消息。需要更开放的对话，可以在隐私设置授权必要时联网。"
                : "I'm Mori in on-device mode. Local bilingual BGE encoders recognize focus, task and break questions, and I use recent records to offer suggestions. I am not a general generative model and never upload local messages. You can explicitly permit online assistance when necessary in Privacy Settings."
        }
        if network.contains(normalized) {
            return chinese ? "我会先尝试本机处理。只有你明确授权后，本机无法可靠回答时才考虑联网；你可以在隐私设置随时撤销。"
                : "I try on-device processing first. Only with your explicit privacy permission may I use online assistance when I cannot reliably answer locally. You can revoke that permission in Settings."
        }
        if privacy.contains(normalized) {
            return chinese ? "设备端建议使用本机近七天的专注统计与未完成任务数量，不需要读取健康原始数据或任务名称。健康卡片只在你授权后本地读取；设备端消息不会自动发给联网服务。"
                : "On-device suggestions use seven-day focus statistics and the unfinished task count, not raw health data or task names. Health cards read locally only after your permission. Local messages are not automatically sent online."
        }
        if memory.contains(normalized) {
            return chinese ? "知序会在本机保留对话记录，也会根据近期专注统计调整建议。但现在的设备端模型不具备连续的通用对话记忆，不能假装记得每一段聊天。"
                : "Zhixu keeps chat history on this device and can adapt suggestions to recent focus statistics. The on-device model cannot maintain general conversational memory, so I will not pretend to remember every exchange."
        }
        if greetings.contains(normalized) {
            return chinese ? "你好。今天不妨从一件很小、你自己愿意做的事开始。也可以直接问我怎么安排专注、休息或任务。"
                : "Hello. Start with one small thing you actually want to do, or ask me about focus, breaks or your tasks."
        }
        if thanks.contains(normalized) {
            return chinese ? "不用客气，按你自己的节奏来。" : "You're welcome. Take it at your own pace."
        }
        if thinking.contains(normalized) {
            return chinese ? "我只在真实处理问题时进入思考状态。能在本机直接理解的问题可能很快结束，不会故意延长动画。更复杂的问题需要实际可用的处理能力和你的联网授权。"
                : "I enter the thinking state only while actually processing a question. A clear on-device question may finish quickly; I don't prolong the animation artificially. More complex questions require available processing and your online permission."
        }
        if checkIn.contains(normalized) {
            return chinese ? "我在。你想开始一轮专注，还是先理清手头的任务？" : "I'm here. Would you like to start a focus session or sort out your tasks first?"
        }
        if lowMood.contains(normalized) {
            return chinese ? "今天不必急着要求自己高效。先给自己一点休息空间，如果愿意，可以从能轻松完成的小事开始。设备端模式无法展开深入对话，也不会把这些消息自动上传。"
                : "You don't need to push yourself to be productive today. Give yourself room to rest, and start with something manageable if you want. On-device mode cannot carry a deeper conversation and will not upload these messages."
        }
        return nil
    }

    static func advice(_ intent: MoriOfflineIntent, context: MoriOfflineContext, chinese: Bool) -> String {
        let minutes = context.nextMinutes
        let result: String
        switch (intent, chinese) {
        case (.start, true): result = "先选一个可以立即动手的小步骤，安排 **\(minutes) 分钟**。这一轮只做这一件事，结束后再决定下一步。"
        case (.start, false): result = "Choose one small action you can start immediately. Set a **\(minutes)-minute** focus session and decide what comes next when it ends."
        case (.distraction, true): result = "下一轮试试 **\(min(15, minutes)) 分钟**。开始前关闭干扰提醒；想到别的事先记下，而不是立刻切换任务。"
        case (.distraction, false): result = "Try a **\(min(15, minutes))-minute** session. Silence distracting notifications and jot down unrelated thoughts instead of switching tasks."
        case (.breakTime, true): result = "先离开正在做的任务，休息约 5 分钟，活动一下。回来后再判断是否适合继续，不必强迫自己连着完成。"
        case (.breakTime, false): result = "Step away for about five minutes, then decide whether to continue. You do not need to force consecutive sessions."
        case (.planning, true): result = "目前有 **\(context.pendingTasks) 项**未完成任务。先挑一件重要且能推进的事，拆成一个 \(minutes) 分钟内可以开始的小步骤。"
        case (.planning, false): result = "You have **\(context.pendingTasks) unfinished tasks**. Pick one important task and make its first step small enough to fit into \(minutes) minutes."
        case (.review, true): result = "过去七天记录了 **\(context.totalMinutes) 分钟、\(context.sessionCount) 轮**专注，其中已标记 \(context.interruptions) 轮中断。\(context.sessionCount == 0 ? "目前还没有足够的记录，不急着评价自己。" : "下一轮可尝试 \(minutes) 分钟，再根据实际体验调整。")"
        case (.review, false): result = "Over the last seven days: **\(context.totalMinutes) minutes in \(context.sessionCount) sessions**, with \(context.interruptions) recorded interruptions. \(context.sessionCount == 0 ? "There is not enough history yet to judge a pattern." : "Try \(minutes) minutes next and adjust based on your experience.")"
        case (.outside, true): result = "我在设备端只能帮助安排专注、休息、任务和复盘。这个问题我不能可靠回答；不会自动发送到联网服务。"
        case (.outside, false): result = "Offline mode can help with focus, breaks, tasks and reviews only. I cannot reliably answer this question and will not send it online automatically."
        }
        return (chinese ? "**设备端建议**\n\n" : "**On-device suggestion**\n\n") + result
    }
}
