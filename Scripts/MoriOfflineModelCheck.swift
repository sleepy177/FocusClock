import Foundation
import CoreML

/// Executes actual pinned Core ML models on the macOS CPU. Only bundled
/// calibration fixtures and synthetic local history are used. No simulator,
/// graphics runtime, network service, or personal records are involved.
@main
struct MoriOfflineModelCheck {
    private static var assertions = 0

    struct Calibration: Decodable {
        let text: String
        let ids: [Int32]
        let mask: [Int32]
        let embedding: [Float]
    }

    enum InjectedFailure: Error { case synchronize, remove }

    static func require(_ result: Bool, _ detail: String) {
        precondition(result, detail)
        assertions += 1
    }

    static func asset(_ name: String) throws -> Data {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "CoachAssets") else {
            throw CocoaError(.fileReadNoSuchFile)
        }
        return try Data(contentsOf: url)
    }

    static func checkContext() {
        let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let week = 7.0 * 24 * 60 * 60
        for age in [0.0, 1.0, week - 1, week] {
            require(MoriOfflineContext.isRecentSession(completedAt: now.addingTimeInterval(-age), durationSeconds: 60, now: now),
                    "valid observed focus at closed seven-day boundary")
        }
        for age in [-1.0, week + 1] {
            require(!MoriOfflineContext.isRecentSession(completedAt: now.addingTimeInterval(-age), durationSeconds: 60, now: now),
                    "future or older-than-seven-day record not treated as recent")
        }
        for seconds in [0, -1] {
            require(!MoriOfflineContext.isRecentSession(completedAt: now, durationSeconds: seconds, now: now),
                    "zero or negative history not claimed as an observed focus")
        }
        require(MoriOfflineContext.isObservedSession(completedAt: now.addingTimeInterval(-week - 1), durationSeconds: 60, now: now),
                "older valid records remain eligible for last-ten observed history")
        require(!MoriOfflineContext.isObservedSession(completedAt: now.addingTimeInterval(1), durationSeconds: 60, now: now),
                "future record excluded even from last-ten observed history")
        let unknown = MoriOfflineContext(sessionCount: 6, totalMinutes: 180, interruptions: 0, pendingTasks: 3,
                                         knownInterruptionSessions: 0)
        let known = MoriOfflineContext(sessionCount: 6, totalMinutes: 180, interruptions: 1, pendingTasks: 3,
                                       knownInterruptionSessions: 2)
        let steady = MoriOfflineContext(sessionCount: 6, totalMinutes: 180, interruptions: 0, pendingTasks: 3,
                                        knownInterruptionSessions: 6)
        require(unknown.nextMinutes == 30, "unknown flag does not fabricate an interruption pattern")
        require(known.nextMinutes == 10, "only two actual known interruption flags determine rate")
        require(steady.nextMinutes == 30, "known uninterrupted records retain existing recommendation")
    }

    static func checkTokenBudget() {
        let tokenizer = MoriWordPiece(vocab: ["[CLS]": 101, "[SEP]": 102, "[UNK]": 100, "[PAD]": 0,
            "focus": 41, "weather": 52, "##ing": 53])
        let prefix = Array(repeating: "focus", count: 94).joined(separator: " ")
        let exact = tokenizer.encode(prefix)
        let truncated = tokenizer.encode(prefix + " weather")
        require(!exact.exceedsContext && exact.mask.reduce(0, +) == 96, "94 content tokens exactly fit CLS and SEP")
        require(truncated.exceedsContext && exact.ids == truncated.ids && exact.mask == truncated.mask,
                "same model-visible prefix conceals meaningful suffix; distinguish truncation")
        let crossing = tokenizer.encode(Array(repeating: "focus", count: 93).joined(separator: " ") + " focusing")
        require(crossing.exceedsContext && crossing.ids == exact.ids, "multi-piece final word crossing budget is incomplete")
        let fits = tokenizer.encode(Array(repeating: "focus", count: 92).joined(separator: " ") + " focusing")
        require(!fits.exceedsContext && fits.ids[94] == 53 && fits.ids[95] == 102, "multi-piece final word exact fit")
        let unknown = tokenizer.encode("focus " + String(repeating: "x", count: 101))
        require(unknown.exceedsContext && unknown.ids[2] == 100, "BERT overlength word is unread content, not dependable advice")
        require(!tokenizer.encode("focus\n  weather").exceedsContext, "normal whitespace and small query unaffected")
    }

    static func checkHistory() throws {
        let manager = FileManager.default
        let folder = manager.temporaryDirectory.appendingPathComponent("focusclock-mori-host-" + UUID().uuidString, isDirectory: true)
        let suite = "focusclock.synthetic.mori." + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else { preconditionFailure("synthetic defaults suite") }
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? manager.removeItem(at: folder)
        }
        let local = MoriChatMessage(role: "user", content: "synthetic local question", localOnly: true)
        let old = [local]
        let next = old + [MoriChatMessage(role: "assistant", content: "synthetic local answer", localOnly: true)]
        let store = MoriConversationStore(directory: folder, defaults: defaults, manager: manager)
        try store.save(old)
        let originalBytes = try Data(contentsOf: store.fileURL)
        require(try store.load() == old, "real synchronized canonical history round trip")

        let duplicate = folder.appendingPathComponent(".pending-" + UUID().uuidString)
        let distinct = folder.appendingPathComponent(".pending-" + UUID().uuidString)
        let unknown = folder.appendingPathComponent(".pending-manual")
        let unrelated = folder.appendingPathComponent("unrelated-marker")
        let link = folder.appendingPathComponent(".pending-" + UUID().uuidString)
        let unsafeFolder = folder.appendingPathComponent(".pending-" + UUID().uuidString, isDirectory: true)
        let unique = Data("synthetic potentially unique copy".utf8)
        try originalBytes.write(to: duplicate)
        try unique.write(to: distinct)
        try originalBytes.write(to: unknown)
        try Data("unrelated synthetic marker".utf8).write(to: unrelated)
        try manager.createSymbolicLink(at: link, withDestinationURL: unrelated)
        try manager.createDirectory(at: unsafeFolder, withIntermediateDirectories: false)
        require(manager.fileExists(atPath: duplicate.path), "exact duplicate fixture exists")
        require(try store.load() == old, "valid canonical remains authority during cleanup")
        require(!manager.fileExists(atPath: duplicate.path), "ordinary load removes only exact duplicate")
        let distinctAfterLoad = try Data(contentsOf: distinct)
        let unknownAfterLoad = try Data(contentsOf: unknown)
        require(distinctAfterLoad == unique && unknownAfterLoad == originalBytes &&
                manager.fileExists(atPath: unrelated.path), "ordinary load preserves potentially unique and non-owned evidence")
        let linkProperties = try link.resourceValues(forKeys: [.isSymbolicLinkKey])
        let folderProperties = try unsafeFolder.resourceValues(forKeys: [.isDirectoryKey])
        require(linkProperties.isSymbolicLink == true && folderProperties.isDirectory == true,
                "ordinary load never removes symlink or directory")

        // A corrupt canonical file must neither read an old duplicate nor
        // erase a potentially informative staging copy.
        try originalBytes.write(to: duplicate)
        let corrupt = Data("not valid JSON".utf8)
        try corrupt.write(to: store.fileURL)
        let legacy = try JSONEncoder().encode(old)
        defaults.set(String(decoding: legacy, as: UTF8.self), forKey: MoriConversationStore.legacyKey)
        do {
            _ = try store.load()
            preconditionFailure("corrupt canonical file was silently accepted")
        } catch {}
        require(try Data(contentsOf: store.fileURL) == corrupt, "corrupt canonical remains untouched")
        require(manager.fileExists(atPath: duplicate.path) && manager.fileExists(atPath: distinct.path),
                "failed read preserves staging evidence")
        require(defaults.object(forKey: MoriConversationStore.legacyKey) != nil, "failed read preserves legacy evidence")

        // Restore the synthetic old canonical to isolate an injected failure
        // at the exact product file-synchronization boundary, before rename.
        try originalBytes.write(to: store.fileURL)
        let pendingBefore = Set(try manager.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix(".pending-") })
        var attemptedSync = false
        let failingStore = MoriConversationStore(directory: folder, defaults: defaults, manager: manager,
                                                 synchronizeReplacement: { replacement in
            attemptedSync = true
            let staged = try Data(contentsOf: replacement)
            require(try JSONDecoder().decode([MoriChatMessage].self, from: staged) == next,
                    "replacement was fully prepared before synchronization")
            require(try Data(contentsOf: store.fileURL) == originalBytes,
                    "canonical still unchanged at synchronization boundary")
            throw InjectedFailure.synchronize
        })
        do {
            try failingStore.save(next)
            preconditionFailure("failed precommit synchronization was accepted")
        } catch InjectedFailure.synchronize {}
        require(attemptedSync, "real save called injectable synchronization boundary")
        require(try Data(contentsOf: store.fileURL) == originalBytes, "failed synchronization preserves canonical bytes")
        require(defaults.object(forKey: MoriConversationStore.legacyKey) != nil,
                "failed synchronization does not delete legacy duplicate")
        let pendingAfter = Set(try manager.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix(".pending-") })
        require(pendingAfter == pendingBefore, "failed save removes only its own new temp; older evidence remains")

        try store.save(next)
        let newCanonical = try Data(contentsOf: store.fileURL)
        require(try store.load() == next, "real synchronized replacement commits complete history")
        let oldAfterSave = try Data(contentsOf: duplicate)
        let distinctAfterSave = try Data(contentsOf: distinct)
        require(oldAfterSave == originalBytes && distinctAfterSave == unique &&
                manager.fileExists(atPath: unrelated.path), "successful commit preserves distinct staging, not just unrelated data")
        require(defaults.object(forKey: MoriConversationStore.legacyKey) == nil,
                "legacy duplicate removed only after successful commit")
        let newDuplicate = folder.appendingPathComponent(".pending-" + UUID().uuidString)
        try newCanonical.write(to: newDuplicate)
        let afterDuplicateLoad = try store.load()
        require(afterDuplicateLoad == next && !manager.fileExists(atPath: newDuplicate.path),
                "new exact canonical duplicate is the only added cleanup candidate")

        // Only explicit confirmation can remove distinct safe app copies.
        // An unverified reserved entry blocks the whole preflight before
        // deleting any valid staging or replacing authoritative history.
        do { _ = try store.clear(); preconditionFailure("unknown staging allowed clear") }
        catch MoriConversationStore.StorageError.cannotVerifyStaging { require(true, "non-UUID or unsafe staging blocks clear") }
        let canonicalAfterPreflight = try Data(contentsOf: store.fileURL)
        let distinctAfterPreflight = try Data(contentsOf: distinct)
        require(canonicalAfterPreflight == newCanonical && distinctAfterPreflight == unique &&
                manager.fileExists(atPath: unknown.path), "failed preflight preserves canonical and distinct contents")
        try manager.removeItem(at: unknown)
        do { _ = try store.clear(); preconditionFailure("unsafe link allowed clear") }
        catch MoriConversationStore.StorageError.cannotVerifyStaging { require(true, "unsafe symlink rejected") }
        require(try Data(contentsOf: unrelated) == Data("unrelated synthetic marker".utf8), "symlink target never touched")
        try manager.removeItem(at: link)
        do { _ = try store.clear(); preconditionFailure("unsafe directory allowed clear") }
        catch MoriConversationStore.StorageError.cannotVerifyStaging { require(true, "unsafe directory rejected") }
        require(manager.fileExists(atPath: unsafeFolder.path) && manager.fileExists(atPath: distinct.path),
                "no recursive deletion or partial removal on unsafe preflight")
        try manager.removeItem(at: unsafeFolder)
        let failingRemoval = MoriConversationStore(directory: folder, defaults: defaults, manager: manager,
            removeStaging: { _ in throw InjectedFailure.remove })
        do { _ = try failingRemoval.clear(); preconditionFailure("blocked staging removal allowed clear") }
        catch InjectedFailure.remove { require(true, "real explicit remove failure is surfaced") }
        let canonicalAfterRemovalFailure = try Data(contentsOf: store.fileURL)
        let distinctAfterRemovalFailure = try Data(contentsOf: distinct)
        require(canonicalAfterRemovalFailure == newCanonical && distinctAfterRemovalFailure == unique,
                "failed staging removal does not replace canonical")

        let cleared = try store.clear()
        let emptyAfterClear = try store.load()
        require(cleared == .complete && emptyAfterClear.isEmpty, "explicit clear commits authoritative empty history")
        require(!manager.fileExists(atPath: distinct.path) && !manager.fileExists(atPath: duplicate.path) &&
                manager.fileExists(atPath: unrelated.path), "clear removes verified own distinct copies, not other files")
        defaults.set(String(decoding: legacy, as: UTF8.self), forKey: MoriConversationStore.legacyKey)
        require(try store.load().isEmpty, "old preference cannot resurrect a confirmed clear")
        require(defaults.object(forKey: MoriConversationStore.legacyKey) == nil,
                "authoritative cleared file wins over interrupted old preference")

        // Model a late new distinct staging file at the real synchronization
        // boundary even though the explicit clear preflight saw none.
        try store.save(next)
        let lateCopy = folder.appendingPathComponent(".pending-" + UUID().uuidString)
        let lateStore = MoriConversationStore(directory: folder, defaults: defaults, manager: manager,
            synchronizeReplacement: { replacement in
                try unique.write(to: lateCopy)
                let handle = try FileHandle(forWritingTo: replacement)
                try handle.synchronize()
                try handle.close()
            })
        let lateClear = try lateStore.clear()
        require(lateClear == .cleanupUnconfirmed, "late distinct staging is honest incomplete cleanup")
        let emptyAfterLateClear = try store.load()
        let remainingLateCopy = try Data(contentsOf: lateCopy)
        require(emptyAfterLateClear.isEmpty && remainingLateCopy == unique,
                "committed empty history stays empty despite unconfirmed residue")
        let retried = try store.clear()
        require(retried == .complete && !manager.fileExists(atPath: lateCopy.path), "explicit retry confirms late residue removed")
    }

    static func main() async throws {
        require(Bundle.main.bundleURL.pathExtension == "app", "native host bundle, not product app or simulator")
        checkContext()
        checkTokenBudget()
        try checkHistory()

        let coach = MoriOfflineCoach()
        let context = MoriOfflineContext(sessionCount: 6, totalMinutes: 100, interruptions: 4,
                                         pendingTasks: 3, knownInterruptionSessions: 6)
        for language in ["zh", "en"] {
            let fixture = try JSONDecoder().decode(Calibration.self, from: asset(language + "-calibration"))
            let assets = try JSONDecoder().decode(MoriOfflineCoach.Assets.self, from: asset(language))
            let tokenized = MoriWordPiece(vocab: assets.vocab).encode(fixture.text)
            require(tokenized.ids == fixture.ids && tokenized.ids.count == 96, "\(language) exact independent BERT IDs")
            require(tokenized.mask == fixture.mask && tokenized.mask.count == 96, "\(language) exact independent attention mask")
            require(!tokenized.exceedsContext, "\(language) real calibration prompt is fully represented")
            // The pinned BGE-small Chinese model is 512-dimensional,
            // while the English model is 384-dimensional. Independently
            // verified in both published specifications and the exact
            // previously packaged calibration / Core ML output metadata.
            let expectedDimension = language == "zh" ? 512 : 384
            require(fixture.embedding.count == expectedDimension && fixture.embedding.allSatisfy(\.isFinite), "\(language) independent FP32 fixture")
            // The production source's DEBUG-only calibration explicitly
            // requests CPU. Subsequent inference reuses the same language's
            // CPU-loaded model; no iPhone Neural Engine is being exercised.
            let actual = try await coach.calibrationEmbedding(fixture.text, language: language)
            require(actual.count == fixture.embedding.count && actual.allSatisfy(\.isFinite), "\(language) actual native FP32 embedding")
            let cosine = zip(actual, fixture.embedding).reduce(Float(0)) { $0 + $1.0 * $1.1 }
            require(cosine.isFinite && cosine > 0.98, "\(language) actual Core ML/source cosine \(cosine)")
            print("Host actual CPU Core ML \(language): 96 IDs/mask, \(expectedDimension) finite embedding elements, source cosine \(cosine).")

            let intent = try await coach.classify(fixture.text, language: language)
            require(intent == .distraction, "\(language) known intent classified by actual native model")
            let advice = try await coach.reply(question: fixture.text, context: context, preferredLanguage: language == "zh" ? "zh-Hans" : "en")
            require(advice.contains(language == "zh" ? "**10 分钟**" : "**10-minute**"),
                    "\(language) true local reply adapts to observed interruptions")
            let actualDecision = try await coach.decision(question: fixture.text, context: context,
                preferredLanguage: language)
            require(actualDecision.canAnswerLocally && actualDecision.text == advice, "real native CPU model, not synthetic routing, identifies an available local answer")

            let outside = language == "zh" ? "今天外面天气怎么样" : "What's the weather today?"
            let outsideIntent = try await coach.classify(outside, language: language)
            require(outsideIntent == .outside, "\(language) known domain-outside input is not invented advice")
            let refused = try await coach.reply(question: outside, context: context, preferredLanguage: language == "zh" ? "zh-Hans" : "en")
            require(refused.contains(language == "zh" ? "不会自动发送到联网服务" : "will not send it online automatically"),
                    "\(language) no silent online fallback for an out-of-domain prompt")
            let deferred = try await coach.decision(question: outside, context: context, preferredLanguage: language)
            require(!deferred.canAnswerLocally && deferred.text == refused, "actual native CPU out-of-domain result requests no network by itself")

            let follow = try await coach.reply(question: outside, context: context, preferredLanguage: language,
                                               previousLocalReply: refused)
            require(follow != refused && follow.utf16.count < refused.utf16.count,
                    "\(language) repeated out-of-domain response is a short concrete clarification, not the same paragraph")
            let next = try await coach.reply(question: outside, context: context, preferredLanguage: language,
                                              previousLocalReply: follow)
            require(next == follow, "\(language) follow-up does not repeat the long privacy introduction")
            let gratitude = try await coach.reply(question: language == "zh" ? "谢谢你" : "thank you",
                                                  context: context, preferredLanguage: language)
            require(gratitude.contains(language == "zh" ? "不用客气" : "welcome"),
                    "\(language) simple gratitude receives a direct honest response")
            let task = try await coach.reply(question: language == "zh" ? "设置一个练习任务" : "create a task",
                                              context: context, preferredLanguage: language)
            require(task.contains(language == "zh" ? "还没有创建任务" : "No task has been created"),
                    "\(language) task request offers the real editor without pretending a write")
            let negated = language == "zh" ? "不要创建任务" : "do not create a task"
            require(!MoriTaskIntent.requestsTaskEditor(negated), "\(language) explicit refusal does not offer an editor")

            // Real bundled vocabulary with two different user questions
            // that formerly reached the model as the same 96 IDs/mask.
            let word = language == "zh" ? "专" : "focus"
            let visible = Array(repeating: word, count: 94).joined(separator: language == "zh" ? "" : " ")
            let longer = visible + (language == "zh" ? "今天外面天气怎么样" : " What's the weather today?")
            let tokenizer = MoriWordPiece(vocab: assets.vocab)
            let first = tokenizer.encode(visible)
            let second = tokenizer.encode(longer)
            require(!first.exceedsContext && second.exceedsContext && first.ids == second.ids && first.mask == second.mask,
                    "\(language) real vocabulary exposes identical visible prefix with unseen suffix")
            let localLimit = try await coach.reply(question: longer, context: context, preferredLanguage: language == "zh" ? "zh-Hans" : "en")
            require(localLimit.contains(language == "zh" ? "不会只看开头" : "will not give advice based only on its beginning"),
                    "\(language) actual local reply abstains on unseen suffix")
            let longIntent = try await coach.classify(longer, language: language)
            require(longIntent == .outside, "\(language) long classification cannot imply a recognized intent")
            print("Host actual CPU Core ML \(language): known distraction, personalized 10-minute advice, out-of-domain abstention and real-vocabulary context-boundary passed.")
        }

        let cancelled = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            do {
                _ = try await coach.reply(question: "synthetic cancelled", context: context, preferredLanguage: "en")
                return false
            } catch is CancellationError {
                return true
            } catch {
                return false
            }
        }.value
        require(cancelled, "pre-cancelled real local reply does not execute inference")
        let localizedChecks = [
            ("zh-Hans", "不会自动联网或发送消息", "本机模型目前只支持中文和英文", "不会只看开头"),
            ("en", "will not send it online automatically", "Chinese and English only", "will not give advice based only on its beginning"),
            ("ko", "자동으로 연결하거나 메시지를 보내지 않습니다", "중국어와 영어만 지원", "앞부분만 보고 답하지 않겠습니다"),
            ("ja", "自動で接続したりメッセージを送信したりすることはありません", "中国語と英語です", "冒頭だけで判断することはしません"),
            ("ru", "Автоматического подключения или отправки сообщений не будет", "только китайский и английский", "не буду отвечать только по его началу")
        ]
        for (language, noSend, unsupportedText, longText) in localizedChecks {
            for question in ["これはテストです", "집중하고 싶어요", "Как сосредоточиться?"] {
                let unsupported = try await coach.reply(question: question, context: context, preferredLanguage: language)
                require(unsupported.contains(noSend) && unsupported.contains(unsupportedText), "\(language) unsupported language notice is honest and localized")
            }
            let long = try await coach.reply(question: Array(repeating: "focus", count: 95).joined(separator: " "),
                                             context: context, preferredLanguage: language)
            require(long.contains(noSend) && long.contains(longText), "\(language) long notice is localized with no automatic online request")
        }
        print("Host actual bilingual offline models and private history: \(assertions) synthetic CPU, context, synchronization and cancellation checks; no simulator or network service.")
    }
}
