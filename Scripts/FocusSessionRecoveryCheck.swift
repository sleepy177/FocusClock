import Foundation
import CoreGraphics

/// Host-only source check. No iOS app, WidgetKit, ActivityKit, XCTest,
/// simulator, real container, or personal records are accessed.
@main
struct FocusSessionRecoveryCheck {
    static func checkDisplayedWidgetStart(at now: Date) throws {
        let suite = "focusclock.synthetic.widget-start." + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else { preconditionFailure("synthetic start suite") }
        defer { defaults.removePersistentDomain(forName: suite) }
        var checks = 0
        func require(_ value: Bool, _ detail: String) {
            precondition(value, detail)
            checks += 1
        }
        // A genuine first-install absence is still a valid idle plan.
        let first = FocusWidgetSharedStore.readForMutation(in: defaults)!
        let initial = FocusWidgetIdleStartExpectation(snapshot: first.snapshot)
        require(!first.wasStored && initial.matches(first.snapshot), "fresh signed default can start")
        require(FocusWidgetIdleStartExpectation.decode(initial.token) == initial, "first token exact round trip")

        var planA = first.snapshot
        planA.title = "synthetic private task A"
        planA.taskID = UUID()
        planA.totalSeconds = 25 * 60
        planA.frozenSeconds = planA.totalSeconds
        planA.updatedAt = now
        require(FocusWidgetSharedStore.commit(planA, basedOn: first, in: defaults), "store real plan A")
        let observedA = FocusWidgetSharedStore.readForMutation(in: defaults)!
        let cachedA = FocusWidgetIdleStartExpectation(snapshot: observedA.snapshot)
        require(FocusWidgetIdleStartExpectation.decode(cachedA.token) == cachedA, "task token exact round trip")
        let tokenFields = try JSONSerialization.jsonObject(with: Data(cachedA.token.utf8)) as! [String: Any]
        require(!cachedA.token.contains(planA.title) && tokenFields["title"] == nil && tokenFields["colorHex"] == nil,
                "display token excludes private title and theme")
        require(!initial.matches(observedA.snapshot), "first-install cached Start cannot start newly selected A")

        var planB = observedA.snapshot
        planB.taskID = UUID()
        planB.title = "synthetic private task B"
        planB.totalSeconds = 60 * 60
        planB.frozenSeconds = planB.totalSeconds
        planB.updatedAt = now.addingTimeInterval(1)
        require(FocusWidgetSharedStore.commit(planB, basedOn: observedA, in: defaults), "store real updated plan B")
        let observedB = FocusWidgetSharedStore.readForMutation(in: defaults)!
        require(!cachedA.matches(observedB.snapshot), "cached A/25 minutes cannot start current B/60")
        let tokenB = FocusWidgetIdleStartExpectation(snapshot: observedB.snapshot)
        require(tokenB.matches(observedB.snapshot), "fresh B is not permanently disabled")

        // Metadata refreshes and language/theme switches must not make
        // the unchanged actual plan unusable.
        var metadata = observedB.snapshot
        metadata.title = "renamed synthetic task"
        metadata.colorHex = "ABCDEF"
        metadata.languageRaw = "ja"
        metadata.todayFocusSeconds = 55
        metadata.updatedAt = now.addingTimeInterval(2)
        require(tokenB.matches(metadata), "unrelated metadata change preserves the same plan")

        var other = metadata
        other.totalSeconds = 1800
        require(!tokenB.matches(other), "changed countdown with the same task is not the displayed plan")
        other = metadata; other.modeRaw = "stopwatch"
        require(!tokenB.matches(other), "same task mode switch rejected")
        other = metadata; other.taskID = nil
        require(!tokenB.matches(other), "unlinked plan is genuinely different")
        other = metadata; other.restoreAfterFocusSeconds = 1200
        require(!tokenB.matches(other), "one-time duration restore is part of the actual plan")
        other = metadata; other.isFocusSession = false
        require(!tokenB.matches(other), "changed focus/rest kind rejected")
        other = metadata
        other.nextPlan = FocusNextPlan(taskID: nil, title: "synthetic hidden plan", colorHex: "123456",
                                       modeRaw: "countdown", totalSeconds: 900)
        require(!tokenB.matches(other), "changed next plan rejected")
        let nextToken = FocusWidgetIdleStartExpectation(snapshot: other)
        let nextFields = try JSONSerialization.jsonObject(with: Data(nextToken.token.utf8)) as! [String: Any]
        let nextPlanFields = nextFields["next"] as! [String: Any]
        require(!nextToken.token.contains("synthetic hidden plan") && nextPlanFields["title"] == nil && nextPlanFields["colorHex"] == nil,
                "next token excludes private title and theme")

        var active = observedB.snapshot
        active.start(at: now.addingTimeInterval(2))
        require(!tokenB.matches(active), "active new owner not touched")
        require(active.hasExpiredCountdown(at: now.addingTimeInterval(7_200)) && !tokenB.matches(active),
                "stale idle button cannot settle a later expired owner")
        require(active.toggle(at: now.addingTimeInterval(3)) && !tokenB.matches(active), "paused owner not touched")
        _ = active.finish(at: now.addingTimeInterval(4))
        let ended = active.idleAfterOneTimeFocus()
        require(!tokenB.matches(ended), "same-duration later finished owner still invalidates old Start")
        require(FocusWidgetIdleStartExpectation(snapshot: ended).matches(ended), "fresh post-end token can start")
        require(FocusWidgetIdleStartExpectation.decode("") == nil &&
                FocusWidgetIdleStartExpectation.decode("{not JSON}") == nil, "missing/malformed hidden token is not a current action")
        let incompatible = tokenB.token.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        require(incompatible != tokenB.token && FocusWidgetIdleStartExpectation.decode(incompatible) == nil, "incompatible token rejected; fresh entry recovers")
        require(FocusWidgetIdleStartExpectation.decode(String(repeating: "x", count: 1025)) == nil, "oversized hidden token rejected")
        print("Host displayed Widget Start: \(checks) synthetic real stored observations, token round trips/privacy, stale duration/task/owner rejection and fresh-plan recovery.")
    }

    static func checkIndependentPlans(at now: Date, defaults: UserDefaults) throws {
        let task = UUID()
        for linked in [false, true] {
            for mode in ["countdown", "stopwatch"] {
                var live = FocusWidgetSnapshot.idle
                live.taskID = task
                live.title = "original"
                live.totalSeconds = 900
                live.restoreAfterFocusSeconds = 1500
                live.start(at: now)
                live.nextPlan = FocusNextPlan(taskID: linked ? task : nil,
                    title: linked ? "edited" : "unlinked", colorHex: "234567",
                    modeRaw: mode, totalSeconds: 1800)
                let bytes = try JSONEncoder().encode(live)
                var ended = try JSONDecoder().decode(FocusWidgetSnapshot.self, from: bytes)
                let end = now.addingTimeInterval(45)
                let natural = ended.finish(at: end)
                let event = FocusWidgetPendingCompletion(snapshot: ended, completedNaturally: natural)
                precondition(event.snapshot.taskID == task && event.snapshot.title == "original")
                precondition(event.snapshot.totalSeconds == 900 && event.snapshot.modeRaw == "countdown")
                let queued = live.recoveringQueuedFinish(event)
                let recorded = live.recoveringRecordedFinish(recordID: event.id, completedAt: end,
                                                              todaySeconds: 45, at: end)
                guard let queued, let recorded else { preconditionFailure("Missing recovered plan") }
                for var idle in [ended.idleAfterOneTimeFocus(), queued, recorded] {
                    precondition(idle.nextPlan == nil && idle.restoreAfterFocusSeconds == nil)
                    precondition(idle.sessionID == live.sessionID && idle.totalSeconds == 1800)
                    idle.start(at: end.addingTimeInterval(1))
                    precondition(idle.sessionID != live.sessionID && idle.taskID == (linked ? task : nil))
                    precondition(idle.title == (linked ? "edited" : "unlinked"))
                    precondition(idle.modeRaw == mode && idle.colorHex == "234567")
                    precondition(idle.recoveringQueuedFinish(event) == nil)
                }
            }
        }
        struct Item: Identifiable, Decodable { let id: Int }
        let original = #"[{"id":1},{"id":"bad"},{"id":2},{"id":2},null]"#
        let partial = FocusCollectionStorage.read(Item.self, from: original)
        precondition(partial.values.map(\.id) == [1, 2] && partial.damaged == original)
        let healthy = FocusCollectionStorage.read(Item.self, from: #"[{"id":1}]"#)
        precondition(healthy.damaged == nil && healthy.values.count == 1)
        let truncated = FocusCollectionStorage.read(Item.self, from: "[")
        precondition(truncated.values.isEmpty && truncated.damaged == "[")
        for key in ["tasks", "records"] {
            for source in [original, original, "["] {
                precondition(FocusCollectionStorage.preserve(source, key: key, defaults: defaults))
            }
            precondition(defaults.data(forKey: key + ".unreadable.v1") == Data(original.utf8))
            precondition(defaults.data(forKey: key + ".unreadable.v1.1") == Data("[".utf8))
            precondition(defaults.object(forKey: key + ".unreadable.v1.2") == nil)
        }
        print("Host timer plans: 12 actual restarts, edited/unlinked plans and journal attribution; two independent malformed and duplicate collection recoveries.")
    }

    static func checkCompletionJournal(at now: Date, defaults: UserDefaults) throws {
        var live = FocusWidgetSnapshot.idle
        live.totalSeconds = 120
        live.title = "exact session"
        live.start(at: now)
        var ended = live
        let natural = ended.finish(at: now.addingTimeInterval(35))
        let event = FocusWidgetPendingCompletion(snapshot: ended, completedNaturally: natural)
        precondition(event.isExactEndedEvent && event.recordedSeconds == 35 && !natural)
        precondition(FocusWidgetSharedStore.enqueuePendingCompletion(event, in: nil) == nil)
        let key = FocusWidgetSharedStore.pendingCompletionKeyPrefix + event.id.uuidString
        let invalid = Data([0xff, 0xfe, 0x00])
        defaults.set(invalid, forKey: key)
        precondition(FocusWidgetSharedStore.enqueuePendingCompletion(event, in: defaults) == nil)
        precondition(defaults.data(forKey: key) == invalid)
        defaults.removeObject(forKey: key)
        let first = FocusWidgetSharedStore.enqueuePendingCompletion(event, in: defaults)
        precondition(first?.recordedSeconds == 35)
        var duplicate = live
        let laterNatural = duplicate.finish(at: now.addingTimeInterval(70))
        let later = FocusWidgetPendingCompletion(snapshot: duplicate, completedNaturally: laterNatural)
        let retained = FocusWidgetSharedStore.enqueuePendingCompletion(later, in: defaults)
        precondition(retained?.recordedSeconds == 35 && retained?.snapshot.sessionCompletedAt == ended.sessionCompletedAt)
        let persisted = try JSONDecoder().decode(FocusWidgetPendingCompletion.self, from: defaults.data(forKey: key)!)
        precondition(persisted.id == event.id && persisted.recordedSeconds == 35)
        defaults.removeObject(forKey: key)

        let exact = ended.legacyPendingCompletion(command: "finish")
        precondition(exact?.recordedSeconds == 35 && exact?.id == event.id)
        let restored = ended.idleAfterOneTimeFocus()
        precondition(restored.restagedAfterCompletion == true)
        precondition(restored.legacyPendingCompletion(command: "finish") == nil)
        precondition(live.recoveringQueuedFinish(event)?.restagedAfterCompletion == true)
        precondition(ended.recoveringQueuedFinish(event)?.restagedAfterCompletion == true)
        precondition(restored.recoveringQueuedFinish(event) == nil)
        var missingID = ended
        missingID.sessionID = nil
        let assigned = UUID()
        precondition(missingID.legacyPendingCompletion(command: "finish") == nil)
        let normalized = missingID.legacyPendingCompletion(command: "finish", identityIfMissing: assigned)
        precondition(normalized?.id == assigned && normalized?.snapshot.sessionID == assigned)
        var oneTime = live
        oneTime.restoreAfterFocusSeconds = 900
        let full = oneTime.finish(at: now.addingTimeInterval(121))
        precondition(full && oneTime.legacyPendingCompletion(command: "finishCompleted")?.recordedSeconds == 120)
        var oldRestaged = oneTime.idleAfterOneTimeFocus()
        oldRestaged.restagedAfterCompletion = nil
        precondition(oldRestaged.legacyPendingCompletion(command: "finishCompleted") == nil)
        var stopwatch = FocusWidgetSnapshot.idle
        stopwatch.modeRaw = "stopwatch"
        stopwatch.start(at: now)
        _ = stopwatch.finish(at: now.addingTimeInterval(42))
        precondition(stopwatch.legacyPendingCompletion(command: "finish")?.recordedSeconds == 42)

        for history in [false, true] {
            for journal in [false, true] {
                let outcome = FocusCompletionWriteOutcome.resolve(historyCommitted: history, journalCommitted: journal)
                precondition((outcome == .blocked) == (!history && !journal))
                precondition((outcome == .historyCommitted) == history)
                precondition((outcome == .journalRetained) == (!history && journal))
            }
        }
        print("Host completion journal: exact 35s first end survives a 70s retry, missing/corrupt write preservation, matching legacy end/idle/natural/stopwatch, 4 write outcomes.")
    }

    static func checkNoHistoryEndsAndLegacyOrdering(at now: Date, defaults: UserDefaults) throws {
        let prefix = FocusWidgetSharedStore.pendingCompletionKeyPrefix
        let legacyKey = FocusWidgetSharedStore.pendingCompletionsKey
        let baseline = 420
        var checked = 0
        var retainedEvents: [FocusWidgetPendingCompletion] = []
        for mode in ["countdown", "stopwatch"] {
            for elapsed in [0, 5, 9] {
                var live = FocusWidgetSnapshot.idle
                live.modeRaw = mode
                live.totalSeconds = 60
                live.updatedAt = now
                live.todayFocusSeconds = baseline
                live.start(at: now)
                var ended = live
                let natural = ended.finish(at: now.addingTimeInterval(Double(elapsed)))
                let event = FocusWidgetPendingCompletion(snapshot: ended, completedNaturally: natural)
                precondition(event.isExactEndedEvent && !event.requiresHistoryRecord && event.recordedSeconds == elapsed)
                precondition(ended.todayFocusSeconds == baseline && ended.todayFocusDuration(at: now) == baseline)
                precondition(FocusWidgetSharedStore.enqueuePendingCompletion(event, in: defaults)?.id == event.id)
                let stored = FocusWidgetSharedStore.pendingCompletion(for: event.id, in: defaults)
                precondition(stored?.requiresHistoryRecord == false)
                precondition(stored.flatMap { live.recoveringQueuedFinish($0) }?.restagedAfterCompletion == true)
                retainedEvents.append(event)
                checked += 1
            }
        }
        for natural in [false, true] {
            var live = FocusWidgetSnapshot.idle
            live.totalSeconds = 60
            live.updatedAt = now
            live.todayFocusSeconds = baseline
            live.start(at: now)
            live.isFocusSession = false
            var ended = live
            let actual = ended.finish(at: now.addingTimeInterval(natural ? 61 : 30))
            precondition(actual == natural && ended.todayFocusSeconds == baseline)
            let event = FocusWidgetPendingCompletion(snapshot: ended, completedNaturally: actual)
            precondition(!event.requiresHistoryRecord && event.recordedSeconds == (natural ? 60 : 30))
            let journal = FocusWidgetSharedStore.enqueuePendingCompletion(event, in: defaults)
            precondition(journal?.id == event.id && journal.flatMap { live.recoveringQueuedFinish($0) } != nil)
            retainedEvents.append(event)
            checked += 1
        }
        precondition(checked == 8)

        // Different-ID old journals and an independent exact legacy hint
        // must survive side by side. Acknowledge only the settled legacy ID.
        var active = FocusWidgetSnapshot.idle
        active.totalSeconds = 120
        active.start(at: now)
        var original = active
        let manual = original.finish(at: now.addingTimeInterval(47))
        let exact = original.legacyPendingCompletion(command: "finish")!
        precondition(!manual && exact.recordedSeconds == 47 && exact.requiresHistoryRecord)
        precondition(retainedEvents.allSatisfy { $0.id != exact.id })
        precondition(FocusWidgetSharedStore.enqueuePendingCompletion(exact, in: defaults)?.id == exact.id)
        precondition(FocusWidgetSharedStore.acknowledgePendingCompletions([exact.id], in: defaults))
        precondition(defaults.object(forKey: prefix + exact.id.uuidString) == nil)
        for retained in retainedEvents {
            precondition(FocusWidgetSharedStore.pendingCompletion(for: retained.id, in: defaults)?.id == retained.id)
        }

        // Before legacy migration, protect its first end from a later
        // duplicate, and do not fall back through a corrupt independent key.
        var later = active
        let laterNatural = later.finish(at: now.addingTimeInterval(80))
        let duplicate = FocusWidgetPendingCompletion(snapshot: later, completedNaturally: laterNatural)
        let legacy = try JSONEncoder().encode([exact, duplicate])
        defaults.set(legacy, forKey: legacyKey)
        precondition(FocusWidgetSharedStore.pendingCompletion(for: exact.id, in: defaults)?.recordedSeconds == 47)
        let corrupt = Data([0xff, 0x00])
        defaults.set(corrupt, forKey: prefix + exact.id.uuidString)
        precondition(FocusWidgetSharedStore.pendingCompletion(for: exact.id, in: defaults) == nil)
        precondition(FocusWidgetSharedStore.enqueuePendingCompletion(duplicate, in: defaults) == nil)
        precondition(defaults.data(forKey: legacyKey) == legacy && defaults.data(forKey: prefix + exact.id.uuidString) == corrupt)
        defaults.removeObject(forKey: prefix + exact.id.uuidString)
        let first = FocusWidgetSharedStore.enqueuePendingCompletion(duplicate, in: defaults)
        precondition(first?.recordedSeconds == 47)
        precondition(FocusWidgetSharedStore.acknowledgePendingCompletions([exact.id], in: defaults))
        precondition(defaults.object(forKey: legacyKey) == nil)
        precondition(FocusWidgetSharedStore.pendingCompletion(for: exact.id, in: defaults) == nil)
        for retained in retainedEvents {
            precondition(FocusWidgetSharedStore.pendingCompletion(for: retained.id, in: defaults) != nil)
        }
        precondition(FocusWidgetSharedStore.acknowledgePendingCompletions(Set(retainedEvents.map(\.id)), in: defaults))

        for required in [false, true] {
            for history in [false, true] {
                for journal in [false, true] {
                    let outcome = FocusCompletionWriteOutcome.resolve(historyRequired: required,
                        historyCommitted: history, journalCommitted: journal)
                    precondition((outcome == .blocked) == (!(required && history) && !journal))
                    precondition((outcome == .historyCommitted) == (required && history))
                }
            }
        }
        var olderIdle = FocusWidgetSnapshot.idle
        olderIdle.sessionID = UUID()
        olderIdle.updatedAt = now.addingTimeInterval(-50)
        precondition(!olderIdle.supersedesCompletion(exact))
        var newer = FocusWidgetSnapshot.idle
        newer.start(at: now.addingTimeInterval(60))
        precondition(newer.supersedesCompletion(exact))
        _ = newer.finish(at: now.addingTimeInterval(65))
        precondition(newer.idleAfterOneTimeFocus().supersedesCompletion(exact))
        precondition(!original.supersedesCompletion(exact))
        print("Host terminal ordering: 8 zero/short/break ends with no history or today increments, eight durable outcomes, unrelated legacy/queued IDs, original legacy first-end and corrupt-key guard, newer-owner protection.")
    }

    static func checkVerifiedTimerTransitions(at now: Date, defaults: UserDefaults) throws {
        let key = FocusWidgetSharedStore.snapshotKey
        defaults.removeObject(forKey: key)
        precondition(FocusWidgetSharedStore.readForMutation(in: nil) == nil)
        let clean = FocusWidgetSharedStore.readForMutation(in: defaults)!
        precondition(!clean.wasStored && !clean.knownIdle && !clean.mayRetireActivity(UUID()))
        var first = clean.snapshot
        first.start(at: now)
        precondition(!FocusWidgetSharedStore.commit(first, basedOn: clean, in: nil))
        precondition(defaults.object(forKey: key) == nil)
        precondition(FocusWidgetSharedStore.commit(first, basedOn: clean, in: defaults))
        let active = FocusWidgetSharedStore.readForMutation(in: defaults)!
        precondition(active.wasStored && active.snapshot.matchesActiveOwner(first.sessionID, paused: false))
        precondition(!active.mayRetireActivity(first.sessionID!) && active.mayRetireActivity(UUID()))
        // Missing a sync hint is not a license to replace this real owner.
        var staleStart = clean.snapshot
        staleStart.start(at: now.addingTimeInterval(1))
        precondition(!FocusWidgetSharedStore.commit(staleStart, basedOn: clean, in: defaults))
        precondition(FocusWidgetSharedStore.readForMutation(in: defaults)?.snapshot.sessionID == first.sessionID)

        var cases = 0
        var observation = active
        for mode in ["countdown", "stopwatch"] {
            for isFocus in [false, true] {
                // Set up a known idle terminal state with verified storage.
                var idle = observation.snapshot
                if idle.isRunning || idle.isPaused { _ = idle.finish(at: now.addingTimeInterval(120)) }
                idle = idle.idleAfterOneTimeFocus()
                idle.modeRaw = mode
                idle.totalSeconds = 180
                idle.updatedAt = now
                precondition(FocusWidgetSharedStore.commit(idle, basedOn: observation, in: defaults))
                let parked = FocusWidgetSharedStore.readForMutation(in: defaults)!
                precondition(parked.knownIdle)
                var run = parked.snapshot
                run.start(at: now)
                run.isFocusSession = isFocus
                let id = run.sessionID!
                precondition(FocusWidgetSharedStore.commit(run, basedOn: parked, in: defaults))
                let running = FocusWidgetSharedStore.readForMutation(in: defaults)!
                precondition(running.snapshot.matchesActiveOwner(id, paused: false))
                var paused = running.snapshot
                precondition(paused.toggle(at: now.addingTimeInterval(20)))
                precondition(FocusWidgetSharedStore.commit(paused, basedOn: running, in: defaults))
                let pauseRead = FocusWidgetSharedStore.readForMutation(in: defaults)!
                precondition(pauseRead.snapshot.matchesActiveOwner(id, paused: true))
                precondition(!pauseRead.snapshot.matchesActiveOwner(id, paused: false))
                precondition(!FocusWidgetSharedStore.commit(run, basedOn: running, in: defaults))
                precondition(pauseRead.snapshot.matchesActiveClock(id: id, running: false, paused: true,
                    mode: mode, total: paused.totalSeconds, end: nil, start: nil, frozen: paused.frozenSeconds))
                precondition(!pauseRead.snapshot.matchesActiveClock(id: id, running: false, paused: true,
                    mode: mode, total: paused.totalSeconds, end: nil, start: nil, frozen: paused.frozenSeconds + 1))
                var resumed = pauseRead.snapshot
                precondition(resumed.toggle(at: now.addingTimeInterval(40)))
                precondition(FocusWidgetSharedStore.commit(resumed, basedOn: pauseRead, in: defaults))
                observation = FocusWidgetSharedStore.readForMutation(in: defaults)!
                precondition(observation.snapshot.matchesActiveOwner(id, paused: false))
                precondition(observation.snapshot.isFocusSession == isFocus)
                precondition(observation.snapshot.matchesActiveClock(id: id, running: true, paused: false,
                    mode: mode, total: resumed.totalSeconds, end: resumed.endDate, start: resumed.startDate,
                    frozen: resumed.frozenSeconds + 4))
                cases += 1
            }
        }
        precondition(cases == 4)

        // The raw data can remain unchanged while a terminal journal alters
        // logical ownership. A previously read pause/resume cannot win.
        var done = observation.snapshot
        let endedNaturally = done.finish(at: now.addingTimeInterval(90))
        let event = FocusWidgetPendingCompletion(snapshot: done, completedNaturally: endedNaturally)
        let beforeRaw = defaults.data(forKey: key)
        precondition(FocusWidgetSharedStore.enqueuePendingCompletion(event, in: defaults)?.id == event.id)
        let endedRead = FocusWidgetSharedStore.readForMutation(in: defaults)!
        precondition(defaults.data(forKey: key) == beforeRaw && endedRead.knownIdle)
        precondition(endedRead.mayRetireActivity(event.id))
        precondition(!endedRead.matches(observation))
        var staleToggle = observation.snapshot
        if staleToggle.toggle(at: now.addingTimeInterval(50)) {
            precondition(!FocusWidgetSharedStore.commit(staleToggle, basedOn: observation, in: defaults))
        }
        precondition(FocusWidgetSharedStore.commit(done.idleAfterOneTimeFocus(), basedOn: endedRead, in: defaults))
        precondition(FocusWidgetSharedStore.acknowledgePendingCompletions([event.id], in: defaults))

        // A corrupt snapshot is not a clean idle timer and is never
        // overwritten by a default start/save/activity retirement.
        let corrupt = Data([0xff, 0xfe, 0x00])
        defaults.set(corrupt, forKey: key)
        precondition(FocusWidgetSharedStore.readForMutation(in: defaults) == nil)
        precondition(!FocusWidgetSharedStore.save(.idle, in: defaults))
        precondition(defaults.data(forKey: key) == corrupt)
        var impossible = FocusWidgetSnapshot.idle
        impossible.isRunning = true
        impossible.endDate = nil
        let bad = try JSONEncoder().encode(impossible)
        defaults.set(bad, forKey: key)
        precondition(FocusWidgetSharedStore.readForMutation(in: defaults) == nil)
        precondition(!FocusWidgetSharedStore.save(.idle, in: defaults))
        precondition(defaults.data(forKey: key) == bad)

        var legacy = FocusWidgetSnapshot.idle
        legacy.start(at: now)
        legacy.sessionID = nil
        let legacyBytes = try JSONEncoder().encode(legacy)
        defaults.set(legacyBytes, forKey: key)
        let old = FocusWidgetSharedStore.readForMutation(in: defaults)!
        precondition(old.snapshot.isRunning && !old.mayRetireActivity(UUID()))
        legacy.sessionID = UUID()
        precondition(FocusWidgetSharedStore.commit(legacy, basedOn: old, in: defaults))
        precondition(FocusWidgetSharedStore.readForMutation(in: defaults)?.snapshot.sessionID == legacy.sessionID)
        defaults.removeObject(forKey: key)
        print("Host verified timer transitions: clean/missing and failed stores, four focus/break countdown/stopwatch start-pause-resume cycles, stale start/phase rejection, same-raw terminal journal, corrupt/impossible snapshot retention and legacy owner normalization.")
    }

    static func checkWidgetRenderAvailability(at now: Date, defaults: UserDefaults) throws {
        let key = FocusWidgetSharedStore.snapshotKey
        defaults.removeObject(forKey: key)
        let fresh = FocusWidgetSharedStore.readForMutation(in: defaults)!
        let idle = FocusWidgetRenderSnapshot.resolve(sharedContainerAvailable: true, observation: fresh, language: "en-US")
        precondition(!fresh.wasStored && idle.availability == .ready && !idle.snapshot.isRunning)
        precondition(idle.snapshot.languageRaw == "en")
        let absentGroup = FocusWidgetRenderSnapshot.resolve(sharedContainerAvailable: false,
            observation: fresh, language: "ja-JP")
        precondition(absentGroup.availability == .noSharedContainer && absentGroup.snapshot.languageRaw == "ja")
        let corrupted = Data("malformed-clock".utf8)
        defaults.set(corrupted, forKey: key)
        let unreadable = FocusWidgetRenderSnapshot.resolve(sharedContainerAvailable: true,
            observation: FocusWidgetSharedStore.readForMutation(in: defaults), language: "ko-KR")
        precondition(unreadable.availability == .unreadable && unreadable.snapshot.languageRaw == "ko")
        precondition(defaults.data(forKey: key) == corrupted)
        defaults.removeObject(forKey: key)
        let clean = FocusWidgetSharedStore.readForMutation(in: defaults)!
        var running = clean.snapshot
        running.languageRaw = "ru"
        running.title = "synthetic task"
        running.start(at: now)
        precondition(FocusWidgetSharedStore.commit(running, basedOn: clean, in: defaults))
        let valid = FocusWidgetRenderSnapshot.resolve(sharedContainerAvailable: true,
            observation: FocusWidgetSharedStore.readForMutation(in: defaults), language: "en")
        precondition(valid.availability == .ready && valid.snapshot.sessionID == running.sessionID)
        precondition(valid.snapshot.title == "synthetic task" && valid.snapshot.languageRaw == "ru")
        defaults.removeObject(forKey: key)
        print("Host Widget rendering: verified real empty/active snapshots, absent App Group and corrupted store distinctly, no fabricated ready state or change to canonical bytes.")
    }

    static func checkCompletionReminderPolicy(at now: Date, defaults: UserDefaults) throws {
        typealias P = FocusCompletionReminderPolicy
        let key = FocusWidgetSharedStore.snapshotKey
        defaults.removeObject(forKey: key)
        let first = FocusWidgetSharedStore.readForMutation(in: defaults)!
        func desire(_ read: FocusWidgetMutationRead?, at time: Date,
                    enabled: Bool = true, authorized: Bool = true,
                    terminal: Set<UUID> = [], sound: Bool = true) -> FocusCompletionReminderDesire {
            P.desire(enabled: enabled, authorized: authorized, observation: read, terminalIDs: terminal,
                sound: sound, now: time)
        }
        precondition(desire(first, at: now) == .clear)
        precondition(desire(nil, at: now) == .holdUncertain)
        precondition(desire(nil, at: now, enabled: false) == .clear)
        precondition(desire(nil, at: now, authorized: false) == .clear)

        var focus = first.snapshot
        focus.totalSeconds = 90
        focus.title = "private synthetic task"
        focus.languageRaw = "en"
        focus.isFocusSession = true
        focus.start(at: now)
        precondition(FocusWidgetSharedStore.commit(focus, basedOn: first, in: defaults))
        let running = FocusWidgetSharedStore.readForMutation(in: defaults)!
        guard case .schedule(let plan) = desire(running, at: now) else { preconditionFailure("Missing real countdown reminder") }
        precondition(plan.sessionID == focus.sessionID && plan.deadline == now.addingTimeInterval(90))
        precondition(!plan.isBreak && plan.sound && P.isOwned(plan.identifier) && plan.identifier == P.identifier(for: plan.sessionID))
        precondition(!plan.title.contains(focus.title) && !plan.body.contains(focus.title))
        precondition(desire(running, at: now, enabled: false) == .clear)
        precondition(desire(running, at: now, authorized: false) == .clear)
        precondition(desire(running, at: plan.deadline) == .clear)
        precondition(desire(running, at: now, terminal: [plan.sessionID]) == .clear)
        guard case .schedule(let quiet) = desire(running, at: now, sound: false) else { preconditionFailure("Missing quiet reminder") }
        precondition(!quiet.sound && quiet.identifier == plan.identifier)

        let foreign = FocusCompletionReminderEntry(identifier: "other-local-reminder", plan: nil)
        let obsoleteID = P.identifier(for: UUID())
        let obsolete = FocusCompletionReminderEntry(identifier: obsoleteID, plan: nil)
        let same = FocusCompletionReminderEntry(identifier: plan.identifier, plan: plan)
        precondition(P.changes(desire: .holdUncertain, pending: [foreign, obsolete, same], delivered: []).remove.isEmpty)
        let none = P.changes(desire: .clear, pending: [foreign, obsolete, same], delivered: [])
        precondition(Set(none.remove) == Set([obsoleteID, plan.identifier]) && none.schedule == nil)
        let dedup = P.changes(desire: .schedule(plan), pending: [foreign, obsolete, same], delivered: [])
        precondition(dedup.remove == [obsoleteID] && dedup.schedule == nil)
        let newRequest = P.changes(desire: .schedule(plan), pending: [foreign], delivered: [])
        precondition(newRequest.remove.isEmpty && newRequest.schedule == plan)
        let replaceSound = P.changes(desire: .schedule(quiet), pending: [same], delivered: [])
        precondition(replaceSound.remove.isEmpty && replaceSound.schedule == quiet)
        let delivered = P.changes(desire: .schedule(plan), pending: [same], delivered: [same])
        precondition(delivered.remove == [plan.identifier] && delivered.schedule == nil)
        precondition(!P.isOwned("focusclock.countdown.end.v1.not-an-id"))

        var pause = running.snapshot
        precondition(pause.toggle(at: now.addingTimeInterval(15)))
        precondition(FocusWidgetSharedStore.commit(pause, basedOn: running, in: defaults))
        let paused = FocusWidgetSharedStore.readForMutation(in: defaults)!
        precondition(desire(paused, at: now.addingTimeInterval(16)) == .clear)
        var resume = paused.snapshot
        precondition(resume.toggle(at: now.addingTimeInterval(35)))
        precondition(FocusWidgetSharedStore.commit(resume, basedOn: paused, in: defaults))
        let resumed = FocusWidgetSharedStore.readForMutation(in: defaults)!
        guard case .schedule(let moved) = desire(resumed, at: now.addingTimeInterval(35)) else { preconditionFailure("Missing resumed reminder") }
        precondition(moved.identifier == plan.identifier && moved.deadline == plan.deadline.addingTimeInterval(20))
        let replaceDeadline = P.changes(desire: .schedule(moved), pending: [same], delivered: [])
        precondition(replaceDeadline.remove.isEmpty && replaceDeadline.schedule == moved)
        var ended = resumed.snapshot
        precondition(ended.finish(at: moved.deadline))
        let endEvent = FocusWidgetPendingCompletion(snapshot: ended, completedNaturally: true)
        precondition(FocusWidgetSharedStore.enqueuePendingCompletion(endEvent, in: defaults) != nil)
        let endedRead = FocusWidgetSharedStore.readForMutation(in: defaults)!
        precondition(desire(endedRead, at: moved.deadline) == .clear)
        precondition(FocusWidgetSharedStore.commit(ended.idleAfterOneTimeFocus(), basedOn: endedRead, in: defaults))
        FocusWidgetSharedStore.acknowledgePendingCompletions([endEvent.id], in: defaults)

        let idle = FocusWidgetSharedStore.readForMutation(in: defaults)!
        var rest = idle.snapshot
        rest.modeRaw = "countdown"
        rest.totalSeconds = 120
        rest.start(at: moved.deadline.addingTimeInterval(1))
        rest.isFocusSession = false
        precondition(FocusWidgetSharedStore.commit(rest, basedOn: idle, in: defaults))
        let breakRead = FocusWidgetSharedStore.readForMutation(in: defaults)!
        guard case .schedule(let restPlan) = desire(breakRead, at: moved.deadline.addingTimeInterval(1))
            else { preconditionFailure("Missing real break countdown reminder") }
        precondition(restPlan.isBreak && restPlan.identifier != plan.identifier && restPlan.title != plan.title)
        var stop = breakRead.snapshot
        _ = stop.finish(at: moved.deadline.addingTimeInterval(2))
        stop = stop.idleAfterOneTimeFocus()
        stop.modeRaw = "stopwatch"
        stop.start(at: moved.deadline.addingTimeInterval(3))
        precondition(FocusWidgetSharedStore.commit(stop, basedOn: breakRead, in: defaults))
        let stopwatch = FocusWidgetSharedStore.readForMutation(in: defaults)!
        precondition(desire(stopwatch, at: moved.deadline.addingTimeInterval(3)) == .clear)

        // Keep the old foreground audio if there was no accepted, matching
        // background sound. Avoid duplicating an accepted late reminder.
        precondition(P.shouldPlayForegroundSound(enabled: true, sessionID: moved.sessionID, completedAt: moved.deadline,
            now: moved.deadline.addingTimeInterval(1), accepted: moved))
        precondition(!P.shouldPlayForegroundSound(enabled: true, sessionID: moved.sessionID, completedAt: moved.deadline,
            now: moved.deadline.addingTimeInterval(4), accepted: moved))
        precondition(P.shouldPlayForegroundSound(enabled: true, sessionID: UUID(), completedAt: moved.deadline,
            now: moved.deadline.addingTimeInterval(4), accepted: moved))
        precondition(P.shouldPlayForegroundSound(enabled: true, sessionID: plan.sessionID, completedAt: plan.deadline,
            now: plan.deadline.addingTimeInterval(4), accepted: quiet))
        precondition(!P.shouldPlayForegroundSound(enabled: false, sessionID: moved.sessionID, completedAt: moved.deadline,
            now: moved.deadline, accepted: nil))
        let recent = P.retainingTerminal(plan.sessionID, in: (0..<40).map { _ in UUID() })
        precondition(recent.count == 32 && recent.last == plan.sessionID)
        defaults.removeObject(forKey: key)
        print("Host completion reminders: explicit opt-in/denied and unreadable-store rules, focus/break vs stopwatch, real same-ID pause/resume/deadline/terminal, exact owned pending replacement and dedupe, unrelated preservation, generic content and late foreground sound guard; no system notification API invoked.")
    }

    static func checkBackgroundPhotoRemoval(root: URL) throws {
        let manager = FileManager.default
        let directory = root.appendingPathComponent("background-photo-tests", isDirectory: true)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        func name() -> String { "zilvzhong_bg_\(UUID().uuidString).jpg" }
        let photo = name()
        let url = FocusBackgroundFileStorage.ownedImageURL(filename: photo, directory: directory)!
        let content = Data("synthetic photo bytes".utf8)
        try content.write(to: url)
        precondition(FocusBackgroundFileStorage.removeOwnedImage(filename: photo, directory: directory))
        precondition(!manager.fileExists(atPath: url.path))
        precondition(FocusBackgroundFileStorage.removeOwnedImage(filename: photo, directory: directory))

        // A non-image object is a refusal, not a successfully removed photo.
        let blocked = name()
        let blockedURL = FocusBackgroundFileStorage.ownedImageURL(filename: blocked, directory: directory)!
        try manager.createDirectory(at: blockedURL, withIntermediateDirectories: false)
        let sentinel = blockedURL.appendingPathComponent("do-not-delete")
        try content.write(to: sentinel)
        precondition(!FocusBackgroundFileStorage.removeOwnedImage(filename: blocked, directory: directory))
        let preserved = try Data(contentsOf: sentinel)
        precondition(preserved == content)
        try manager.removeItem(at: blockedURL)
        try content.write(to: blockedURL)
        precondition(FocusBackgroundFileStorage.removeOwnedImage(filename: blocked, directory: directory))

        let target = directory.appendingPathComponent("non-gallery-user-data")
        try content.write(to: target)
        let linked = name()
        let linkURL = FocusBackgroundFileStorage.ownedImageURL(filename: linked, directory: directory)!
        try manager.createSymbolicLink(at: linkURL, withDestinationURL: target)
        precondition(!FocusBackgroundFileStorage.removeOwnedImage(filename: linked, directory: directory))
        let targetData = try Data(contentsOf: target)
        precondition(targetData == content)
        precondition(!FocusBackgroundFileStorage.removeOwnedImage(filename: "../" + photo, directory: directory))
        precondition(!FocusBackgroundFileStorage.removeOwnedImage(filename: "non-gallery-user-data", directory: directory))
        print("Host background photos: actual owned deletion, known absence, refused directory/symlink/traversal, original bytes preserved and retry succeeded.")
    }

    static func checkAtomicFocusRecords(root: URL, defaults: UserDefaults) throws {
        struct Item: Codable, Identifiable, Equatable { let id: Int }
        let key = FocusRecordStore.legacyKey
        let original = #"[{"id":1},{"id":"bad"},{"id":2},{"id":2},null]"#
        defaults.set(original, forKey: key)
        let directory = root.appendingPathComponent("focus-records", isDirectory: true)
        let store = FocusRecordStore(directory: directory, defaults: defaults)
        let legacy = try store.load(Item.self)
        precondition(legacy.values == [Item(id: 1), Item(id: 2)] && legacy.damaged == original)
        precondition(defaults.string(forKey: key) == original)
        try store.save(legacy.values, preserving: legacy.damaged)
        let originalCopy = try Data(contentsOf: directory.appendingPathComponent("records-unreadable-v1.json"))
        precondition(originalCopy == Data(original.utf8) && defaults.object(forKey: key) == nil)
        // A stale preference after a process interruption must not replace
        // the canonical file. A confirmed deletion leaves authoritative [].
        defaults.set(#"[{"id":99}]"#, forKey: key)
        let loaded = try store.load(Item.self)
        precondition(loaded.values == legacy.values && loaded.damaged == nil)
        try store.save([Item(id: 2)], preserving: nil)
        let afterDeletion = try store.load(Item.self)
        precondition(afterDeletion.values == [Item(id: 2)])
        try store.save([Item](), preserving: nil)
        defaults.set(original, forKey: key)
        let empty = try store.load(Item.self)
        precondition(empty.values.isEmpty && empty.damaged == nil)

        // A newly damaged canonical file is recovered without replacing the
        // exact original until a verified backup has been made.
        let partial = #"[{"id":7},null]"#
        try Data(partial.utf8).write(to: store.fileURL)
        let recovered = try store.load(Item.self)
        precondition(recovered.values == [Item(id: 7)] && recovered.damaged == partial)
        try store.save(recovered.values, preserving: recovered.damaged)
        let secondCopy = try Data(contentsOf: directory.appendingPathComponent("records-unreadable-v1.1.json"))
        precondition(secondCopy == Data(partial.utf8))
        let stable = try store.load(Item.self)
        precondition(stable.values == [Item(id: 7)] && stable.damaged == nil)
        let invalid = Data([0xff, 0xfe, 0x00])
        try invalid.write(to: store.fileURL)
        defaults.set(original, forKey: key)
        do {
            _ = try store.load(Item.self)
            preconditionFailure("Unreadable canonical history fell back to an old preference")
        } catch {}
        let same = try Data(contentsOf: store.fileURL)
        precondition(same == invalid && defaults.string(forKey: key) == original)

        let blocker = root.appendingPathComponent("focus-record-blocker")
        try Data("blocked".utf8).write(to: blocker)
        let blocked = FocusRecordStore(directory: blocker, defaults: defaults)
        do {
            try blocked.save([Item(id: 7)], preserving: original)
            preconditionFailure("Impossible focus history replacement was accepted")
        } catch {}
        let stillBlocked = try Data(contentsOf: blocker)
        precondition(stillBlocked == Data("blocked".utf8) && defaults.string(forKey: key) == original)
        defaults.removeObject(forKey: key)
        print("Host atomic focus records: exact legacy/canonical damage backups, stale preference isolation, deletion, invalid UTF-8 and blocked writes preserved.")
    }

    static func checkTaskBoardStorage(root: URL, defaults: UserDefaults) throws {
        struct Item: Codable, Identifiable, Equatable {
            let id: Int
            let completed: Bool
        }
        let key = FocusRecordStore.taskLegacyKey
        let historyKey = FocusRecordStore.legacyKey
        let historyOriginal = "[history-must-not-change]"
        let original = #"[{"id":1,"completed":false},null,{"id":2,"completed":true}]"#
        defaults.set(original, forKey: key)
        defaults.set(historyOriginal, forKey: historyKey)
        let directory = root.appendingPathComponent("focus-tasks", isDirectory: true)
        let taskStore = FocusRecordStore(directory: directory, defaults: defaults,
            legacyPreferenceKey: key, fileStem: "tasks-v1", damagedStem: "tasks-unreadable-v1")
        let legacy = try taskStore.load(Item.self)
        precondition(legacy.values == [Item(id: 1, completed: false), Item(id: 2, completed: true)])
        precondition(legacy.damaged == original && defaults.string(forKey: key) == original)
        try taskStore.save(legacy.values, preserving: legacy.damaged)
        let originalCopy = try Data(contentsOf: directory.appendingPathComponent("tasks-unreadable-v1.json"))
        precondition(originalCopy == Data(original.utf8))
        precondition(defaults.object(forKey: key) == nil && defaults.string(forKey: historyKey) == historyOriginal)
        // A stale legacy board must not replace a canonical completion or deletion.
        try taskStore.save([Item(id: 1, completed: true)], preserving: nil)
        defaults.set(original, forKey: key)
        let completed = try taskStore.load(Item.self)
        precondition(completed.values == [Item(id: 1, completed: true)])
        try taskStore.save([Item](), preserving: nil)
        defaults.set(original, forKey: key)
        let empty = try taskStore.load(Item.self)
        precondition(empty.values.isEmpty && empty.damaged == nil)

        // Force failure before canonical rename while keeping existing task
        // bytes and the required damaged-source backup. Editing/deleting
        // cannot succeed when that backup is not actually writable.
        try taskStore.save([Item(id: 7, completed: false)], preserving: nil)
        let before = try Data(contentsOf: taskStore.fileURL)
        let backupBlocker = directory.appendingPathComponent("tasks-unreadable-v1.1.json", isDirectory: true)
        try FileManager.default.createDirectory(at: backupBlocker, withIntermediateDirectories: false)
        do {
            try taskStore.save([Item(id: 7, completed: true)], preserving: "[bad-new-original]")
            preconditionFailure("Task edit accepted despite required unreadable backup")
        } catch {}
        let current = try Data(contentsOf: taskStore.fileURL)
        precondition(current == before && defaults.string(forKey: historyKey) == historyOriginal)
        try FileManager.default.removeItem(at: backupBlocker)
        try taskStore.save([Item](), preserving: "[bad-new-original]")
        let retry = try taskStore.load(Item.self)
        precondition(retry.values.isEmpty)
        let retryCopy = try Data(contentsOf: directory.appendingPathComponent("tasks-unreadable-v1.1.json"))
        precondition(retryCopy == Data("[bad-new-original]".utf8))
        defaults.removeObject(forKey: key)
        defaults.removeObject(forKey: historyKey)
        print("Host task board: independent legacy/canonical records, damaged backup, completion/deletion, failed edit preserved exact prior bytes and retry.")
    }

    static func checkHistoricalInsightsAndSleep() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        func date(_ day: Int, _ hour: Int, _ minute: Int = 0, _ month: Int = 12) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
        }
        let deletedTask = UUID(), otherTask = UUID()
        let samples = [
            FocusInsightSample(id: UUID(), taskID: deletedTask, taskTitle: "old name", title: "old name",
                colorHex: "111111", completedAt: date(24, 23, 58), durationSeconds: 10),
            FocusInsightSample(id: UUID(), taskID: deletedTask, taskTitle: "new name", title: "new name",
                colorHex: "222222", completedAt: date(25, 0, 2), durationSeconds: 29),
            FocusInsightSample(id: UUID(), taskID: otherTask, taskTitle: nil, title: "legacy captured",
                colorHex: "333333", completedAt: date(25, 0, 7), durationSeconds: 5),
            FocusInsightSample(id: UUID(), taskID: nil, taskTitle: nil, title: "unlinked",
                colorHex: "444444", completedAt: date(25, 12), durationSeconds: 63),
            FocusInsightSample(id: UUID(), taskID: nil, taskTitle: nil, title: "previous month",
                colorHex: "444444", completedAt: date(30, 23, 59, 11), durationSeconds: 180)
        ]
        let summary = FocusInsightsPolicy.taskSummaries(Array(samples.prefix(4)))
        precondition(summary.groups.count == 2 && summary.unassignedCount == 1)
        precondition(summary.groups[0] == HistoricalTaskInsight(id: deletedTask, title: "new name",
            colorHex: "222222", totalSeconds: 39, sessionCount: 2))
        precondition(summary.groups[1].id == otherTask && summary.groups[1].title == "legacy captured")
        let bins = FocusInsightsPolicy.monthlyCompletionBins(samples, anchor: date(25, 12), calendar: calendar)
        precondition(bins.count == 12 && bins[0].seconds == 34 && bins[6].seconds == 63 && bins[11].seconds == 10)
        precondition(FocusInsightsPolicy.sumSeconds(bins.map(\.seconds)) == 107)
        precondition(FocusInsightsPolicy.sumSeconds([Int.max, 1, -1]) == Int.max)

        let now = date(25, 8), night = FocusSleepWindowPolicy.nightEnding(on: now, calendar: calendar)!
        precondition(night.start == date(24, 18) && night.end == date(25, 12))
        let previous = FocusSleepWindowPolicy.precedingNights(at: now, calendar: calendar)
        precondition(previous.count == 7 && previous.first?.start == date(17, 18) && previous.last?.end == date(24, 12))
        let nightSamples = [
            DateInterval(start: date(24, 17), end: date(24, 19)),
            DateInterval(start: date(24, 23), end: date(25, 3)),
            DateInterval(start: date(25, 2), end: date(25, 5)),
            DateInterval(start: date(25, 7), end: date(25, 13))
        ]
        let observed = DateInterval(start: night.start, end: now)
        precondition(FocusSleepWindowPolicy.sleepHours(nightSamples, in: observed) == 8)
        precondition(FocusSleepWindowPolicy.sleepHours(nightSamples, in: night) == 12)
        precondition(FocusSleepWindowPolicy.sleepHours(nightSamples, in: previous[0]) == nil)
        let dayWindow = DateInterval(start: date(18, 0), end: date(25, 0))
        precondition(FocusSleepWindowPolicy.completeDay(start: date(24, 0), end: date(25, 0), within: dayWindow))
        precondition(!FocusSleepWindowPolicy.completeDay(start: date(25, 0), end: date(26, 0), within: dayWindow))
        precondition(FocusSleepWindowPolicy.positive(.infinity) == nil && FocusSleepWindowPolicy.positive(.nan) == nil)
        precondition(FocusSleepWindowPolicy.nonnegative(-1) == nil && FocusSleepWindowPolicy.ratio(0, 10) == 0)
        precondition(FocusSleepWindowPolicy.ratio(10, 0) == nil)
        print("Host historical insights and health windows: deleted/renamed and unassigned task history, exact short-second month bins, overlapping midnight sleep stages clipped to comparable windows, partial-day and invalid-metric rejection.")
    }

    // Forward-map actual interior points with the inverse shader's parameters.
    // A positive old overflow count ensures the former clipping is exercised.
    static func checkCardSupport() {
        var samples = 0
        var oldOverflow = 0
        for width in [132.0, 167.0, 232.0, 284.0] {
            for index in 0..<4 {
                let dx = (index % 2 == 0 ? -1.0 : 1.0) * (width / 2 + 6)
                let dy = index < 2 ? 117.0 : 225.0
                let delay = Double(index) / 10
                for frame in 1..<100 {
                    let p = Double(frame) / 100
                    let pulse = sin(Double.pi * p)
                    let angle = (0.75 + delay * 1.4) * p * p + 0.24 * pulse
                    let ix = -(dx * cos(angle) - dy * sin(angle)) / hypot(dx, dy)
                    let iy = -(dx * sin(angle) + dy * cos(angle)) / hypot(dx, dy)
                    let pad = MoriTidalBounds.padding(size: CGSize(width: width, height: 96),
                        inward: CGPoint(x: ix, y: iy), progress: p, delay: delay)
                    let scale = hypot(ix + 1e-5, iy)
                    let nx = (ix + 1e-5) / scale, ny = iy / scale
                    let span = hypot(width / 2, 48.0)
                    let contract = max(0.018, pow(1 - p, 1.35))
                    for x in [19 - width / 2, width / 2 - 19] {
                        for y in [-43.0, 43.0] {
                            let spin = (0.64 * pulse + delay * 0.75 * p) * (1 - hypot(x, y) / (2 * span))
                            let a = x * nx + y * ny, b = y * nx - x * ny
                            let u = a * cos(spin) + b * sin(spin)
                            let v = b * cos(spin) - a * sin(spin)
                            let radial = u * contract * (1 + 2.30 * pulse)
                            let hook = 0.42 * pulse * u * abs(u) / span
                            let lateral = v * contract * (1 - 0.62 * pulse) + hook
                            let ex = abs(radial * nx - lateral * ny) - width / 2
                            let ey = abs(radial * ny + lateral * nx) - 48
                            if max(ex, ey) > 52 { oldOverflow += 1 }
                            precondition(ex <= Double(pad.width) && ey <= Double(pad.height))
                            samples += 1
                        }
                    }
                }
            }
        }
        precondition(samples == 6336 && oldOverflow > 0)
        print("Host card support: \(samples) moving samples, \(oldOverflow) beyond old fixed padding, none outside new bounds.")
    }

    @MainActor
    static func main() async {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var cases = 0
        for mode in ["countdown", "stopwatch"] {
            for paused in [false, true] {
                for temporaryPlan in [false, true] {
                    var stale = FocusWidgetSnapshot.idle
                    stale.modeRaw = mode
                    stale.totalSeconds = 120
                    stale.restoreAfterFocusSeconds = temporaryPlan && mode == "countdown" ? 600 : nil
                    stale.todayFocusSeconds = 0
                    stale.start(at: now)
                    if paused { precondition(stale.toggle(at: now.addingTimeInterval(30))) }
                    let end = now.addingTimeInterval(40)
                    var final = stale
                    let naturally = final.finish(at: end)
                    precondition(!naturally)
                    let event = FocusWidgetPendingCompletion(snapshot: final, completedNaturally: naturally)
                    guard let idle = stale.recoveringQueuedFinish(event) else {
                        preconditionFailure("A queued end for exactly this logical session was lost")
                    }
                    precondition(!idle.isRunning && !idle.isPaused && idle.sessionID == stale.sessionID)
                    precondition(idle.sessionCompletedAt == end)
                    precondition(idle.startDate == nil && idle.endDate == nil)
                    precondition(idle.todayFocusSeconds == (paused ? 30 : 40))
                    if temporaryPlan && mode == "countdown" {
                        precondition(idle.totalSeconds == 600 && idle.restoreAfterFocusSeconds == nil)
                    }
                    var newer = idle
                    newer.start(at: end.addingTimeInterval(1))
                    precondition(newer.sessionID != stale.sessionID)
                    precondition(newer.recoveringQueuedFinish(event) == nil)
                    precondition(stale.recoveringRecordedFinish(recordID: newer.sessionID!, completedAt: end,
                                                              todaySeconds: 73, at: end) == nil)
                    let recovery = end.addingTimeInterval(300)
                    guard let recordedIdle = stale.recoveringRecordedFinish(recordID: stale.sessionID!,
                        completedAt: end, todaySeconds: 73, at: recovery) else {
                        preconditionFailure("An already committed session was resurrected")
                    }
                    precondition(!recordedIdle.isRunning && !recordedIdle.isPaused)
                    precondition(recordedIdle.sessionCompletedAt == end && recordedIdle.updatedAt == recovery)
                    precondition(recordedIdle.todayFocusSeconds == 73)
                    precondition(recordedIdle.frozenSeconds == (mode == "countdown" ? recordedIdle.totalSeconds : 0))
                    cases += 1
                }
            }
        }
        print("Host Foundation recovery passed: \(cases) timer/stopwatch/pause/temporary-plan combinations; new ID and old-end replay both checked.")
        // Same logical ID/attribute policy as production ActivityKit.
        var a = FocusWidgetSnapshot.idle
        a.start(at: now)
        let aID = a.sessionID!
        var b = a
        b.start(at: now.addingTimeInterval(1))
        let bID = b.sessionID!
        let candidates = [
            FocusActivityDescriptor(activityID: "z-duplicate-b", sessionID: bID.uuidString),
            FocusActivityDescriptor(activityID: "older-a", sessionID: aID.uuidString),
            FocusActivityDescriptor(activityID: "a-current-b", sessionID: bID.uuidString.lowercased()),
            FocusActivityDescriptor(activityID: "legacy-random", sessionID: UUID().uuidString)
        ]
        let partition = FocusActivitySessionPolicy.partition(candidates, sessionID: bID)
        precondition(partition.keeper == "a-current-b")
        precondition(Set(partition.obsolete) == Set(["older-a", "z-duplicate-b", "legacy-random"]))
        precondition(FocusActivitySessionPolicy.owns(b, sessionID: bID))
        precondition(!FocusActivitySessionPolicy.owns(b, sessionID: aID))
        precondition(!FocusActivitySessionPolicy.matches(bID.uuidString, sessionID: aID))
        precondition(FocusActivitySessionPolicy.matches(aID.uuidString, sessionID: aID))
        // Cached signed widget actions target what is actually visible,
        // not whichever unrelated timer started later.
        func accepts(_ id: String, _ phase: String, _ fallback: Bool = false, _ shared: Bool = true) -> Bool {
            FocusActivitySessionPolicy.acceptsWidgetCommand(b, expectedID: id, expectedPhase: phase,
                currentFallback: fallback, hasSharedContainer: shared)
        }
        precondition(!accepts(aID.uuidString, "running"))
        precondition(accepts(bID.uuidString, "running"))
        precondition(!accepts(bID.uuidString, "paused"))
        precondition(accepts("", "", true, true))
        precondition(accepts("", "", true, false))
        precondition(!accepts("", "", false, false))
        precondition(b.toggle(at: now.addingTimeInterval(2)))
        precondition(!accepts(bID.uuidString, "running"))
        precondition(accepts(bID.uuidString, "paused"))
        precondition(b.isPaused && FocusActivitySessionPolicy.owns(b, sessionID: bID))
        _ = b.finish(at: now.addingTimeInterval(3))
        precondition(!FocusActivitySessionPolicy.owns(b, sessionID: bID))

        // Actual production serial gate, with a deliberately yielding old
        // ActivityKit operation. The later update cannot overtake its end.
        let queue = FocusActivitySerialQueue()
        var trace: [String] = []
        _ = queue.enqueue {
            trace.append("A begin")
            await Task.yield()
            trace.append("A end")
        }
        _ = queue.enqueue {
            trace.append("B begin")
            await Task.yield()
            trace.append("B end")
        }
        let latest = queue.enqueue { trace.append("C") }
        await latest.value
        precondition(trace == ["A begin", "A end", "B begin", "B end", "C"])
        await queue.enqueue { trace.append("D") }.value
        precondition(trace.last == "D")
        print("Host Activity ownership passed: immutable same-session partition, pause/end/current guards, 8 signed/fallback cached command checks, 4 serial effects.")

        // Actual local pigment parser, not a mock of the selected color.
        precondition(!MoriAppearance.pearl.isCustom && MoriAppearance.pearl.storedHex.isEmpty)
        for invalid in ["", "#0", "#GG1199", "1234567", "##123456", "红色"] {
            precondition(MoriAppearance(storedHex: invalid) == .pearl)
        }
        let blue = MoriAppearance(storedHex: "  #86b4e5  ")
        precondition(blue.isCustom && blue.storedHex == "#86B4E5")
        precondition(abs(blue.red - 134.0 / 255.0) < 0.000001)
        precondition(abs(blue.green - 180.0 / 255.0) < 0.000001)
        precondition(abs(blue.blue - 229.0 / 255.0) < 0.000001)
        for rgb in [(0.0, 0.0, 0.0), (1.0, 1.0, 1.0), (1.0, 0.0, 0.0),
                    (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), (0.50, 0.20, 0.75)] {
            let hex = MoriAppearance.hex(red: rgb.0, green: rgb.1, blue: rgb.2)!
            let resolved = MoriAppearance(storedHex: hex)
            precondition(resolved.isCustom)
            precondition(abs(Double(resolved.red) - rgb.0) <= 0.5 / 255 + 0.000001)
            precondition(abs(Double(resolved.green) - rgb.1) <= 0.5 / 255 + 0.000001)
            precondition(abs(Double(resolved.blue) - rgb.2) <= 0.5 / 255 + 0.000001)
        }
        precondition(MoriAppearance.hex(red: -1, green: 0.5, blue: 2) == "#0080FF")
        precondition(MoriAppearance.hex(red: .nan, green: 0, blue: 0) == nil)
        print("Host Mori pigment passed: default, 6 invalid inputs, canonical RGB, 6 round trips, gamut clamp and invalid component guard.")

        var dockCases = 0
        for live in [false, true] {
            for measured in [false, true] {
                for room in [false, true] {
                    for parked in [false, true] {
                        for dragging in [false, true] {
                            let result = MoriDockRecovery.resolve(live: live, measured: measured, hasRoom: room,
                                                                  parked: parked, dragging: dragging)
                            let expected: MoriDockRecovery = !live || !measured || room ? .none
                                : (parked ? .restoreBottom : (dragging ? .cancelDrag : .none))
                            precondition(result == expected)
                            dockCases += 1
                        }
                    }
                }
            }
        }
        print("Host Mori dock recovery passed: \(dockCases) actual policy combinations, no UI.")

        // Real Foundation file transactions in a fresh, private host test
        // location, never an actual iOS container or user's conversation.
        do {
            let fm = FileManager.default
            let root = fm.temporaryDirectory.appendingPathComponent("focusclock-history-host-" + UUID().uuidString, isDirectory: true)
            try fm.createDirectory(at: root, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: root) }
            let suite = "focusclock-history-host-" + UUID().uuidString
            guard let defaults = UserDefaults(suiteName: suite) else { preconditionFailure("test defaults unavailable") }
            defer { defaults.removePersistentDomain(forName: suite) }
            try checkDisplayedWidgetStart(at: now)
            try checkIndependentPlans(at: now, defaults: defaults)
            try checkCompletionJournal(at: now, defaults: defaults)
            try checkNoHistoryEndsAndLegacyOrdering(at: now, defaults: defaults)
            try checkVerifiedTimerTransitions(at: now, defaults: defaults)
            try checkWidgetRenderAvailability(at: now, defaults: defaults)
            try checkAtomicFocusRecords(root: root, defaults: defaults)
            try checkTaskBoardStorage(root: root, defaults: defaults)
            try checkBackgroundPhotoRemoval(root: root)
            try checkCompletionReminderPolicy(at: now, defaults: defaults)
            checkHistoricalInsightsAndSleep()
            checkCardSupport()
            let legacy = #"[{"role":"user","content":"legacy synthetic"},{"role":"assistant","content":"local synthetic","localOnly":true}]"#
            let store = MoriConversationStore(directory: root.appendingPathComponent("history", isDirectory: true), defaults: defaults)

            let empty = try store.load()
            precondition(empty.isEmpty)
            defaults.set(legacy, forKey: MoriConversationStore.legacyKey)
            let migrated = try store.load()
            precondition(migrated.count == 2 && migrated[0].content == "legacy synthetic")
            precondition(migrated[0].recipientEndpoint == nil && migrated[1].localOnly)
            precondition(defaults.object(forKey: MoriConversationStore.legacyKey) == nil)
            let reloaded = try store.load()
            precondition(reloaded == migrated) // including stable local IDs

            let recipient = try MoriAIService.normalizedChatURL(endpoint: "https://EXAMPLE.com:443/api/chat?ignored=yes#fragment").absoluteString
            precondition(recipient == "https://example.com/api/chat")
            let other = "https://other.example/chat"
            let tagged = MoriChatMessage(role: "user", content: "consented synthetic", recipientEndpoint: recipient)
            try store.save(migrated + [tagged])
            defaults.set(legacy, forKey: MoriConversationStore.legacyKey) // simulated interrupted preference cleanup
            let committed = try store.load()
            precondition(committed == migrated + [tagged])
            precondition(defaults.object(forKey: MoriConversationStore.legacyKey) == nil)
            // Explicit clear must remove abandoned private staging copies
            // and commit an authoritative empty file; unrelated app files stay.
            let pending = store.fileURL.deletingLastPathComponent().appendingPathComponent(".pending-synthetic")
            let unrelated = store.fileURL.deletingLastPathComponent().appendingPathComponent("unrelated-test-marker")
            try Data("temporary synthetic".utf8).write(to: pending)
            try Data("not history".utf8).write(to: unrelated)
            try store.clear()
            precondition(!fm.fileExists(atPath: pending.path) && fm.fileExists(atPath: unrelated.path))
            defaults.set(legacy, forKey: MoriConversationStore.legacyKey)
            let cleared = try store.load()
            precondition(cleared.isEmpty && defaults.object(forKey: MoriConversationStore.legacyKey) == nil)
            precondition(fm.fileExists(atPath: store.fileURL.path))

            // A corrupt canonical record must never fall back to or discard
            // the old preference, and malformed migration must not create a file.
            let corrupt = MoriConversationStore(directory: root.appendingPathComponent("corrupt"), defaults: defaults)
            try fm.createDirectory(at: corrupt.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let invalid = Data("not a conversation".utf8)
            try invalid.write(to: corrupt.fileURL)
            defaults.set(legacy, forKey: MoriConversationStore.legacyKey)
            do { _ = try corrupt.load(); preconditionFailure("corrupt canonical fell back") } catch {}
            let unchanged = try Data(contentsOf: corrupt.fileURL)
            precondition(unchanged == invalid && defaults.string(forKey: MoriConversationStore.legacyKey) == legacy)
            let malformed = MoriConversationStore(directory: root.appendingPathComponent("malformed"), defaults: defaults)
            defaults.set("not JSON", forKey: MoriConversationStore.legacyKey)
            do { _ = try malformed.load(); preconditionFailure("invalid legacy migrated") } catch {}
            precondition(defaults.string(forKey: MoriConversationStore.legacyKey) == "not JSON")
            precondition(!fm.fileExists(atPath: malformed.fileURL.path))

            let blocker = root.appendingPathComponent("blocked")
            try Data("blocking file".utf8).write(to: blocker)
            let blocked = MoriConversationStore(directory: blocker, defaults: defaults)
            defaults.set(legacy, forKey: MoriConversationStore.legacyKey)
            do { _ = try blocked.load(); preconditionFailure("blocked migration unexpectedly succeeded") } catch {}
            precondition(defaults.string(forKey: MoriConversationStore.legacyKey) == legacy)
            do { try blocked.clear(); preconditionFailure("blocked clear unexpectedly succeeded") } catch {}
            precondition(defaults.string(forKey: MoriConversationStore.legacyKey) == legacy)

            // Exercise the real request encoder without calling URLSession,
            // Worker or any other network endpoint.
            let same = MoriChatMessage(role: "assistant", content: "same synthetic", recipientEndpoint: recipient)
            let otherHistory = MoriChatMessage(role: "assistant", content: "other synthetic", recipientEndpoint: other)
            let latest = MoriChatMessage(role: "user", content: "latest synthetic", recipientEndpoint: recipient)
            let wire = try MoriAIService.makeRequestBody(messages: migrated + [otherHistory, same, latest], recipientEndpoint: recipient)
            guard let object = try JSONSerialization.jsonObject(with: wire) as? [String: Any],
                  let sent = object["messages"] as? [[String: String]] else { preconditionFailure("invalid wire") }
            precondition(sent.count == 2 && sent[0]["content"] == "same synthetic" && sent[1]["content"] == "latest synthetic")
            precondition(sent.allSatisfy { Set($0.keys) == Set(["role", "content"]) })
            do { _ = try MoriAIService.makeRequestBody(messages: [latest], recipientEndpoint: other); preconditionFailure("wrong recipient forwarded") } catch {}
            do { _ = try MoriAIService.makeRequestBody(messages: [MoriChatMessage(role: "user", content: "local synthetic", localOnly: true)], recipientEndpoint: recipient); preconditionFailure("local item forwarded") } catch {}
            // Exact live mode and consent are required before sending or
            // accepting a response. These are the actual service predicates,
            // checked with synthetic text and no URLSession request.
            precondition(MoriAIService.permitsOnlineRequest(localMode: false, messageRecipient: recipient,
                configuredEndpoint: recipient, consentedEndpoint: recipient))
            precondition(!MoriAIService.permitsOnlineRequest(localMode: true, messageRecipient: recipient,
                configuredEndpoint: recipient, consentedEndpoint: recipient))
            precondition(!MoriAIService.permitsOnlineRequest(localMode: false, messageRecipient: recipient,
                configuredEndpoint: recipient, consentedEndpoint: ""))
            precondition(!MoriAIService.permitsOnlineRequest(localMode: false, messageRecipient: recipient,
                configuredEndpoint: other, consentedEndpoint: recipient))
            precondition(!MoriAIService.permitsOnlineRequest(localMode: false, messageRecipient: recipient,
                configuredEndpoint: other, consentedEndpoint: other))
            precondition(!MoriAIService.permitsOnlineRequest(localMode: false, messageRecipient: nil,
                configuredEndpoint: recipient, consentedEndpoint: recipient))
            precondition(!MoriAIService.permitsOnlineRequest(localMode: false, messageRecipient: recipient,
                configuredEndpoint: "http://example.invalid/chat", consentedEndpoint: recipient))
            print("Host Mori online permission: exact current mode, recipient and consent accepted; local selection, withdrawal, changed recipient, unknown provenance and insecure endpoint rejected without network.")
            print("Host Mori local history passed: empty, legacy migration, stable IDs, authoritative reload/clear, orphan cleanup, malformed/corrupt/blocked retention, isolated recipient-only wire.")
            
            // Actual pure source policies used by the physical composer and
            // the shared visual grid, not a simulator or a painted preview.
            var poseCases = 0
            for width in [168, 320, 390, 430, 540, 620, 768, 850, 1100] as [CGFloat] {
                for regular in [false, true] {
                    let grid = FocusVisualGrid.resolve(width: width, regular: regular)
                    let visible = grid.visibleWidth(in: width)
                    precondition(visible > 0 && visible + 2 * grid.horizontalMargin == min(width, grid.contentMaxWidth))
                    let limit = width / 2 - 22
                    var lastScale: CGFloat = 1
                    for i in 0...64 {
                        let dx = width * CGFloat(i) / 64
                        let raw = min(limit, dx)
                        let right = MoriComposerDragPose.resolve(translation: CGSize(width: dx, height: -70),
                            clamped: CGSize(width: raw, height: -70), viewportWidth: width, contentWidth: visible, travelLimit: limit)
                        let left = MoriComposerDragPose.resolve(translation: CGSize(width: -dx, height: -70),
                            clamped: CGSize(width: -raw, height: -70), viewportWidth: width, contentWidth: visible, travelLimit: limit)
                        precondition(right.scale >= 0.42 - 0.0001 && right.scale <= lastScale + 0.0001)
                        precondition(abs(right.offset.width) + visible * right.scale / 2 <= width / 2 - 3 + 0.0001)
                        precondition(abs(left.offset.width + right.offset.width) < 0.0001 &&
                                     abs(left.scale - right.scale) < 0.0001 && right.offset.height == -70)
                        precondition(abs(right.offset.width) <= limit + 0.0001)
                        if i == 0 { precondition(right.scale == 1 && right.offset.width == 0) }
                        lastScale = right.scale
                        poseCases += 2
                    }
                }
            }
            precondition(MoriComposerDragPose.resolve(translation: CGSize(width: 0, height: 0), clamped: CGSize(width: 0, height: 0), viewportWidth: 0,
                contentWidth: 0, travelLimit: 0) == .rest)

            var fieldCases = 0
            for parked in [false, true] {
                let period = parked ? 9.2 : 10.8
                let first = MoriAmbientFieldProfile.sample(elapsed: 0, docked: parked, reduceMotion: false)
                precondition(MoriAmbientFieldProfile.sample(elapsed: period, docked: parked, reduceMotion: false) == first)
                let still = MoriAmbientFieldProfile.sample(elapsed: 0, docked: parked, reduceMotion: true)
                var previous = first
                for i in 0...1000 {
                    let sample = MoriAmbientFieldProfile.sample(elapsed: period * Double(i) / 1000, docked: parked, reduceMotion: false)
                    precondition(sample.angleDegrees.isFinite && sample.strength >= 0.44 && sample.strength <= 0.88)
                    precondition(abs(sample.angleDegrees - previous.angleDegrees) < 1 &&
                                 abs(sample.strength - previous.strength) < 0.01)
                    precondition(MoriAmbientFieldProfile.sample(elapsed: Double(i), docked: parked, reduceMotion: true) == still)
                    previous = sample
                    fieldCases += 1
                }
            }
            var directDock = FocusDirectDockState(initial: 0)
            let selections = [1, 2, 3, 0, 1, 3, 2, 2, 0]
            for tab in selections {
                let previous = directDock.active
                precondition(directDock.select(tab) == (previous != tab))
                precondition(directDock.active == tab && directDock.mounted.filter { directDock.owns($0) }.count == 1)
            }
            precondition(directDock.mounted == Set([0, 1, 2, 3]))
            print("Host Focus visual grid and Mori drag passed: \(poseCases) actual bounded symmetric poses; \(fieldCases) smooth ambient samples, stable Reduce Motion, \(selections.count) immediate state-preserving Dock selections.")

            var flightSamples = 0
            // Actual normalized source/target reference for the Metal
            // whole-orb navigation path, including compact/landscape sizes.
            for aspect in [0.44, 0.56, 0.75, 1.0, 1.33, 1.8] as [CGFloat] {
                for (source, target) in [(CGPoint(x: 0, y: 0.2), CGPoint(x: 0, y: 0.64)),
                                         (CGPoint(x: -0.30, y: -0.10), CGPoint(x: 0.10, y: 0.42))] {
                    let from: CGFloat = 0.15, to: CGFloat = 0.19
                    let start = MoriPortalFlightReference.sample(progress: 0, source: source, target: target,
                        sourceScale: from, targetScale: to, aspect: aspect)
                    let finish = MoriPortalFlightReference.sample(progress: 1, source: source, target: target,
                        sourceScale: from, targetScale: to, aspect: aspect)
                    precondition(hypot(start.center.x-source.x, start.center.y-source.y) < 0.0001 && hypot(finish.center.x-target.x, finish.center.y-target.y) < 0.0001 && start.scale == from)
                    precondition(abs(finish.scale - to) < 0.0001 && start.roll == 0 && finish.roll == 0)
                    var last = start
                    for j in 0...100 {
                        let p = CGFloat(j) / 100
                        let step = MoriPortalFlightReference.sample(progress: p, source: source, target: target,
                            sourceScale: from, targetScale: to, aspect: aspect)
                        precondition(step.scale > 0 && abs(step.center.x) < 1 && abs(step.center.y) < 1)
                        precondition(hypot(step.center.x-last.center.x, step.center.y-last.center.y) < 0.04)
                        precondition(abs(step.scale-last.scale) < 0.02)
                        if j == 50 { precondition(step.scale > (from + to)/2 && abs(step.center.x-(source.x+target.x)/2) > 0.03) }
                        // A reversed frame at the same progress is the same intact orb.
                        let reverse = MoriPortalFlightReference.sample(progress: 1 - CGFloat(100-j)/100,
                            source: source, target: target, sourceScale: from, targetScale: to, aspect: aspect)
                        precondition(hypot(step.center.x-reverse.center.x, step.center.y-reverse.center.y) < 0.0001)
                        last = step
                        flightSamples += 1
                    }
                }
            }
            let leaders = MoriThinkingRingReference.leaderIndices(bodyCount: 36_864)
            precondition(leaders.count == 44 && Set(leaders.map { $0 % 44 }) == Set(0..<44))
            precondition(leaders.allSatisfy { $0 >= 0 && $0 < 36_864 })
            var ringSamples = 0
            for slot in 0..<MoriThinkingRingReference.count {
                let staticTick = MoriThinkingRingReference.sample(slot: slot, elapsed: 0, reducedMotion: true)
                for n in 0...120 {
                    let tick = MoriThinkingRingReference.sample(slot: slot, elapsed: Double(n)/10, reducedMotion: false)
                    precondition(tick.radius >= 0.64 && tick.radius <= 0.701)
                    precondition(tick.length >= 0.0599 && tick.length <= 0.0741 && tick.alpha >= 0.80 && tick.alpha <= 0.901)
                    // Full tick width is well below the gap between adjacent radial centers.
                    precondition(tick.length * 2 * 0.26 < 2*tick.radius*sin(Double.pi/44))
                    let held = MoriThinkingRingReference.sample(slot: slot, elapsed: Double(n)/10, reducedMotion: true)
                    precondition(held.radius == staticTick.radius && held.length == staticTick.length && held.alpha == staticTick.alpha)
                    ringSamples += 1
                }
            }
            print("Host Mori whole-orb flight and thought ring: \(flightSamples) bounded reversible flight samples; 44 unique body leaders, \(ringSamples) soft rounded-tick reference samples and unchanged static motion accessibility.")

        } catch {
            preconditionFailure("Host Mori storage regression: \(error)")
        }
    }
}
