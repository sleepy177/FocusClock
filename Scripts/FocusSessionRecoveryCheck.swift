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
    }
}
