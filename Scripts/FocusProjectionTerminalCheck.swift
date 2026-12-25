import Foundation

/// Exercises the real shared clock and independent journal with synthetic
/// local defaults. Never calls ActivityKit or posts a notification.
@main
struct FocusProjectionTerminalCheck {
    private static var count = 0

    static func require(_ value: Bool, _ message: String) {
        precondition(value, message)
        count += 1
    }

    static func liveSnapshot(at now: Date, seconds: Int = 120,
                             mode: String = "countdown", isFocus: Bool = true) -> FocusWidgetSnapshot {
        var snapshot = FocusWidgetSnapshot.idle
        snapshot.modeRaw = mode
        snapshot.totalSeconds = seconds
        snapshot.frozenSeconds = mode == "countdown" ? seconds : 0
        snapshot.updatedAt = now
        snapshot.start(at: now)
        // Widget Start is intentionally focus; an actual App-started break
        // publishes the same running clock with isFocusSession=false.
        snapshot.isFocusSession = isFocus
        return snapshot
    }

    static func terminal(_ live: FocusWidgetSnapshot, at end: Date) -> FocusWidgetPendingCompletion {
        var snapshot = live
        let natural = snapshot.finish(at: end)
        return FocusWidgetPendingCompletion(snapshot: snapshot, completedNaturally: natural)
    }

    static func main() throws {
        let suite = "focusclock.synthetic.projection." + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else { preconditionFailure("synthetic defaults") }
        defer { defaults.removePersistentDomain(forName: suite) }
        let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        let a = liveSnapshot(at: now)
        let idA = a.sessionID!
        require(FocusWidgetSharedStore.save(a, in: defaults), "real active A storage")
        let before = FocusWidgetSharedStore.readForMutation(in: defaults)!
        let rawActive = defaults.data(forKey: FocusWidgetSharedStore.snapshotKey)!
        require(before.snapshot.isRunning && before.snapshot.sessionID == idA, "observed same-ID active clock")

        let proposed = terminal(a, at: now.addingTimeInterval(35))
        require(proposed.isExactEndedEvent && proposed.recordedSeconds == 35, "exact proposed terminal event")
        require(!FocusActivitySessionPolicy.mayRequestJournaledFinish(nil, observation: before),
                "failed/unaccepted journal cannot request retirement")
        require(!FocusActivitySessionPolicy.mayRequestJournaledFinish(proposed, observation: before),
                "uncommitted proposal never retires a still-live same ID")

        guard let accepted = FocusWidgetSharedStore.enqueuePendingCompletion(proposed, in: defaults) else {
            preconditionFailure("real independent first terminal journal")
        }
        let terminalRead = FocusWidgetSharedStore.readForMutation(in: defaults)!
        require(terminalRead.knownIdle && terminalRead.snapshot.sessionID == idA,
                "actual effective read is terminal after verified journal")
        require(defaults.data(forKey: FocusWidgetSharedStore.snapshotKey) == rawActive,
                "raw persisted active bytes intentionally remain, effective journal wins")
        require(FocusActivitySessionPolicy.mayRequestJournaledFinish(accepted, observation: terminalRead),
                "verified terminal independently permits same-ID projection retirement")

        // The stale pre-journal compare/read is a real rejected raw
        // next-plan write. The actual independent journal, not that write,
        // is sufficient for retiring a safely observed terminal projection.
        require(!FocusWidgetSharedStore.commit(accepted.snapshot.idleAfterOneTimeFocus(), basedOn: before, in: defaults),
                "second raw publication rejected by actual changed effective ownership")
        require(defaults.data(forKey: FocusWidgetSharedStore.snapshotKey) == rawActive, "failed raw publication changes no raw bytes")
        require(FocusWidgetSharedStore.pendingCompletion(for: idA, in: defaults)?.recordedSeconds == 35,
                "projection retirement does not acknowledge or rewrite journal")
        require(FocusActivitySessionPolicy.mayRequestJournaledFinish(accepted,
            observation: FocusWidgetSharedStore.readForMutation(in: defaults)),
                "journaled old clock can end despite failed raw idle publication")

        // Storage loss or corruption is not permission to end an unknown
        // running Activity, even when a previously accepted end is in memory.
        defaults.removeObject(forKey: FocusWidgetSharedStore.snapshotKey)
        require(!FocusActivitySessionPolicy.mayRequestJournaledFinish(accepted,
            observation: FocusWidgetSharedStore.readForMutation(in: defaults)), "missing raw observation is not known idle")
        defaults.set(Data("synthetic corrupt clock".utf8), forKey: FocusWidgetSharedStore.snapshotKey)
        require(FocusWidgetSharedStore.readForMutation(in: defaults) == nil, "corrupt raw observation is not readable")
        require(!FocusActivitySessionPolicy.mayRequestJournaledFinish(accepted,
            observation: FocusWidgetSharedStore.readForMutation(in: defaults)), "unreadable storage cannot retire activity")
        defaults.set(rawActive, forKey: FocusWidgetSharedStore.snapshotKey)
        let recovered = FocusWidgetSharedStore.readForMutation(in: defaults)!
        require(FocusActivitySessionPolicy.mayRequestJournaledFinish(accepted, observation: recovered),
                "restored known terminal re-enables safe retirement")

        // A widget may begin a new immutable B before the foreground
        // finally retries A. Retire only A, never a same-ID live B.
        var next = recovered.snapshot
        next.start(at: now.addingTimeInterval(40))
        let idB = next.sessionID!
        require(idA != idB, "new start has distinct logical identity")
        require(FocusWidgetSharedStore.commit(next, basedOn: recovered, in: defaults), "new owner can commit from terminal effective state")
        let newOwner = FocusWidgetSharedStore.readForMutation(in: defaults)!
        require(newOwner.snapshot.isRunning && newOwner.snapshot.sessionID == idB, "B really owns current running state")
        require(FocusActivitySessionPolicy.mayRequestJournaledFinish(accepted, observation: newOwner),
                "older journal may retire A while distinct B is live")
        let proposedB = terminal(next, at: now.addingTimeInterval(50))
        require(!FocusActivitySessionPolicy.mayRequestJournaledFinish(proposedB, observation: newOwner),
                "no stale terminal request can retire same live B")
        require(FocusActivitySessionPolicy.matches(idA.uuidString, sessionID: accepted.id) &&
                !FocusActivitySessionPolicy.matches(idB.uuidString, sessionID: accepted.id),
                "actual immutable Activity match protects new owner")
        require(FocusWidgetSharedStore.pendingCompletion(for: idA, in: defaults) != nil,
                "old journal remains independently pending for history")

        // Invalid ended content cannot be used for early projection finish.
        var invalid = accepted
        invalid.snapshot.isRunning = true
        require(!FocusActivitySessionPolicy.mayRequestJournaledFinish(invalid, observation: newOwner),
                "reject invalid purported terminal even when a different owner exists")

        let cases: [(String, Bool, Int, TimeInterval)] = [
            ("countdown", true, 60, 60), ("countdown", false, 60, 15),
            ("stopwatch", true, 60, 0), ("countdown", true, 60, 3)
        ]
        for (mode, focus, duration, age) in cases {
            defaults.removePersistentDomain(forName: suite)
            let live = liveSnapshot(at: now, seconds: duration, mode: mode, isFocus: focus)
            require(FocusWidgetSharedStore.save(live, in: defaults), "fixture active clock stored")
            let exact = terminal(live, at: now.addingTimeInterval(age))
            require(exact.isExactEndedEvent, "actual natural/break/short terminal is exact")
            let committed = FocusWidgetSharedStore.enqueuePendingCompletion(exact, in: defaults)
            require(committed != nil, "fixture actual independent terminal journal")
            require(FocusActivitySessionPolicy.mayRequestJournaledFinish(committed,
                observation: FocusWidgetSharedStore.readForMutation(in: defaults)),
                "natural, break, stopwatch zero and short end retire only journaled projection")
            if !focus || age < 10 {
                require(committed?.requiresHistoryRecord == false,
                        "break or short round can retire Activity without inventing history")
            }
        }
        let deadline = now.addingTimeInterval(120)
        let late = deadline.addingTimeInterval(5)
        let acceptedReminder = FocusCompletionReminderPlan(sessionID: idA, deadline: deadline,
            isBreak: false, language: "en", sound: true)
        var window = FocusForegroundSoundWindow()
        window.becameActive(at: now)
        window.becameActive(at: now.addingTimeInterval(60))
        require(window.since == now, "return from transient inactive does not reset actual foreground window")
        require(FocusCompletionReminderPolicy.shouldPlayForegroundSound(enabled: true, sessionID: idA,
            completedAt: deadline, now: late, accepted: acceptedReminder, foregroundSince: window.since),
            "owned system foreground notification is suppressed, so a late in-app callback still plays selected sound")
        require(!FocusCompletionReminderPolicy.shouldPlayForegroundSound(enabled: false, sessionID: idA,
            completedAt: deadline, now: late, accepted: acceptedReminder, foregroundSince: window.since),
            "known foreground never overrides user disabled completion sound")

        window.enteredBackground()
        require(window.since == nil, "real background invalidates continuous foreground evidence")
        window.becameActive(at: deadline.addingTimeInterval(3))
        require(window.since == deadline.addingTimeInterval(3), "next true foreground establishes a new interval")
        require(!FocusCompletionReminderPolicy.shouldPlayForegroundSound(enabled: true, sessionID: idA,
            completedAt: deadline, now: late, accepted: acceptedReminder, foregroundSince: window.since),
            "deadline before real return keeps existing possible-background dedupe")
        require(!FocusCompletionReminderPolicy.shouldPlayForegroundSound(enabled: true, sessionID: idA,
            completedAt: deadline, now: late, accepted: acceptedReminder),
            "unknown process lifecycle retains conservative background dedupe without delivery claim")
        require(FocusCompletionReminderPolicy.shouldPlayForegroundSound(enabled: true, sessionID: idB,
            completedAt: deadline, now: late, accepted: acceptedReminder, foregroundSince: window.since),
            "different logical reminder cannot suppress the current completion sound")
        require(FocusCompletionReminderPolicy.shouldPlayForegroundSound(enabled: true, sessionID: idA,
            completedAt: deadline, now: late, accepted: nil, foregroundSince: window.since),
            "no accepted reminder does not suppress the selected sound")

        print("Host journaled Activity retirement and foreground sound: \(count) actual owner, raw-publication failure, durable terminal, no-history and foreground-window cases; no ActivityKit or notifications invoked.")
    }
}
