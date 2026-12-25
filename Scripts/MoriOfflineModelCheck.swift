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

    enum InjectedFailure: Error { case synchronize }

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

        let stale = folder.appendingPathComponent(".pending-synthetic")
        let unrelated = folder.appendingPathComponent("unrelated-marker")
        try Data("synthetic stale copy".utf8).write(to: stale)
        try Data("unrelated synthetic marker".utf8).write(to: unrelated)
        require(manager.fileExists(atPath: stale.path), "abandoned staging fixture exists")
        require(try store.load() == old, "valid canonical remains authority during cleanup")
        require(!manager.fileExists(atPath: stale.path) && manager.fileExists(atPath: unrelated.path),
                "successful authoritative load removes only abandoned staging")

        // A corrupt canonical file must neither read an old duplicate nor
        // erase a potentially informative staging copy.
        try Data("synthetic stale copy".utf8).write(to: stale)
        let corrupt = Data("not valid JSON".utf8)
        try corrupt.write(to: store.fileURL)
        let legacy = try JSONEncoder().encode(old)
        defaults.set(String(decoding: legacy, as: UTF8.self), forKey: MoriConversationStore.legacyKey)
        do {
            _ = try store.load()
            preconditionFailure("corrupt canonical file was silently accepted")
        } catch {}
        require(try Data(contentsOf: store.fileURL) == corrupt, "corrupt canonical remains untouched")
        require(manager.fileExists(atPath: stale.path), "failed read preserves staging evidence")
        require(defaults.object(forKey: MoriConversationStore.legacyKey) != nil, "failed read preserves legacy evidence")

        // Restore the synthetic old canonical to isolate an injected failure
        // at the exact product file-synchronization boundary, before rename.
        try originalBytes.write(to: store.fileURL)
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
        let pending = try manager.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix(".pending-") }
        require(pending == [stale.lastPathComponent], "failed save removes only its own new temp; older copy remains")

        try store.save(next)
        require(try store.load() == next, "real synchronized replacement commits complete history")
        require(!manager.fileExists(atPath: stale.path) && manager.fileExists(atPath: unrelated.path),
                "successful commit cleans abandoned staging, not unrelated data")
        require(defaults.object(forKey: MoriConversationStore.legacyKey) == nil,
                "legacy duplicate removed only after successful commit")
        try Data("synthetic stale copy for clear".utf8).write(to: stale)
        try store.clear()
        require(try store.load().isEmpty, "explicit clear commits authoritative empty history")
        require(!manager.fileExists(atPath: stale.path) && manager.fileExists(atPath: unrelated.path),
                "clear removes abandoned private copies, not other files")
        defaults.set(String(decoding: legacy, as: UTF8.self), forKey: MoriConversationStore.legacyKey)
        require(try store.load().isEmpty, "old preference cannot resurrect a confirmed clear")
        require(defaults.object(forKey: MoriConversationStore.legacyKey) == nil,
                "authoritative cleared file wins over interrupted old preference")
    }

    static func main() async throws {
        require(Bundle.main.bundleURL.pathExtension == "app", "native host bundle, not product app or simulator")
        checkContext()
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
            let advice = try await coach.reply(question: fixture.text, context: context, preferChinese: language == "zh")
            require(advice.contains(language == "zh" ? "**10 分钟**" : "**10-minute**"),
                    "\(language) true local reply adapts to observed interruptions")
            let outside = language == "zh" ? "今天外面天气怎么样" : "What's the weather today?"
            let outsideIntent = try await coach.classify(outside, language: language)
            require(outsideIntent == .outside, "\(language) known domain-outside input is not invented advice")
            let refused = try await coach.reply(question: outside, context: context, preferChinese: language == "zh")
            require(refused.contains(language == "zh" ? "不会自动发送到联网服务" : "will not send it online automatically"),
                    "\(language) no silent online fallback for an out-of-domain prompt")
            print("Host actual CPU Core ML \(language): known distraction, personalized 10-minute advice, out-of-domain abstention passed.")
        }

        let cancelled = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            do {
                _ = try await coach.reply(question: "synthetic cancelled", context: context, preferChinese: false)
                return false
            } catch is CancellationError {
                return true
            } catch {
                return false
            }
        }.value
        require(cancelled, "pre-cancelled real local reply does not execute inference")
        let unsupported = try await coach.reply(question: "これはテストです", context: context, preferChinese: false)
        require(unsupported.contains("will not send it online automatically"), "unsupported local language abstains without network")
        print("Host actual bilingual offline models and private history: \(assertions) synthetic CPU, context, synchronization and cancellation checks; no simulator or network service.")
    }
}
