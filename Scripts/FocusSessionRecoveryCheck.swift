import Foundation

/// Host-only source check. No iOS app, WidgetKit, ActivityKit, XCTest,
/// simulator, real container, or personal records are accessed.
@main
struct FocusSessionRecoveryCheck {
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
            print("Host Mori local history passed: empty, legacy migration, stable IDs, authoritative reload/clear, orphan cleanup, malformed/corrupt/blocked retention, isolated recipient-only wire.")
        } catch {
            preconditionFailure("Host Mori storage regression: \(error)")
        }
    }
}
