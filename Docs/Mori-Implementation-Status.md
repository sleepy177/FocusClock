# Mori Implementation Status

Branch: `work/mori-life-system`

## Implemented in the current vertical slice

- Mori's continuity is persisted locally: activity/rest tendencies, curiosity, interaction count, last interaction and last meaningful action.
- FocusClock events update Mori independently: start, pause, resume, completion, interruption and direct touch.
- Local behavior inputs include recent focus records, interruption rate, task category/load, planned duration and optional HealthKit-derived readiness.
- HealthKit influence is confidence-aware. Raw HealthKit samples are not sent to a server. This readiness estimate is not a medical assessment.
- During focus, Mori selects low-intensity supportive presence; during breaks it selects rest-oriented behavior. Quiet Mode suppresses autonomous behavior.
- Idle behavior includes breathing/observing beats and state-driven actions. The blink model exists, but true eyelid animation is not implemented.
- Mori appears only in Insights, as most recently specified. The character animation conveys its own action; redundant action-description copy is not rendered.
- The full-screen Mori detail view now uses a safe-area-aware floating Liquid Glass chat composer, a pinned close header and automatic conversation scrolling. Health metric cards are built only from available HealthKit samples and adapt their grid to the number of readable metrics.
- HealthKit permission controls are centralized in Mori's health section; the duplicate toggle was removed from the nested readiness page. Sleep intervals from multiple HealthKit sources are merged, and legacy `.asleep` samples are included to avoid missing or double-counted sleep. Seven-day baselines require at least three observed days; RHR and HRV are reduced to daily medians before calculating the baseline median.
- Lock Screen Live Activity uses native `.glassEffect` on iOS 26+ and a translucent material fallback on iOS 17–25.
- Mori AI chat now requires explicit first-use permission per configured endpoint; the disclosure states that chat text and recent conversation context are sent to the configured service/DeepSeek and excludes HealthKit, focus and device data. Permission can be revoked in Settings.
- Energy pose is separated from instantaneous behavior: low/balanced/high derives from slowly decaying Mori tendencies.
- Touch feedback no longer crossfades between energy poses.
- Action recording is deterministic; quiet-idle and repeated actions do not reset cooldown timestamps.
- Both WidgetKit widgets support small/medium/large families. The Start widget and Today widget expose Start / Pause / Resume AppIntent controls; snapshots preserve the selected task ID and app language. CI and physical-device validation are pending.

## Canonical visual reference and asset status

The only approved visual reference is the user's `IMG_7836.jpeg` (1444×1536). The user clarified that it is a composite made by combining two earlier images; it is **not** a high-resolution production sprite sheet or a clean transparent source.

Use it as a visual specification only. Reconstruct three separate transparent production poses while preserving exact character identity, proportions, top sprout, side leaf silhouette, layered cape, face, palette and shading. Do not add features or redesign the character. Validate each pose against the reference before integrating.

The user has personally inspected and approved the three 2048×2048 RGBA transparent PNGs (`mori_low_energy_2048.png`, `mori_balanced_2048.png`, `mori_high_energy_2048.png`). The three approved runtime images are stored directly in their matching `Assets.xcassets` image sets. Chat thinking reuses the active approved pose with restrained whole-character motion; no unapproved fourth artwork asset is used. The build workflow validates only the three approved images. `project.yml` registers `Assets.xcassets` as app resources.

## Animation status

The renderer still uses conservative full-character SwiftUI/programmatic motion and shadow response. It does not have a completed skeletal rig or independent head, eyelid, leaf, cape or limb articulation. True blinking, gaze animation, cape physics and authored multi-phase action sequences remain incomplete.

## Required validation

1. Focus start → supportive presence without proactive interruption.
2. Pause → calm observation; resume → supportive presence.
3. Completed focus → individualized recovery/stretch action.
4. Interrupted focus → settling action without disappointment or negative language.
5. Active break → resting action.
6. Low-confidence/missing health data → no strong health-driven behavior.
7. Recent interruptions and task load influence behavior without becoming a score or diagnosis.
8. Touch → acknowledge touch, update familiarity and open Mori detail space.
9. Quiet Mode → no autonomous gestures.
10. Autonomous gestures disabled → Mori remains quietly present.
11. App background/inactive → animation pauses; return restores coherent action.
12. Reduce Motion → no continuous motion.
13. Confirm artwork remains visually identical to the approved reference.
14. Confirm animation cadence does not cause thermal/battery regression on physical devices.
15. Validate widget snapshot updates across start, pause, resume, finish, break and relaunch.
16. Validate widget extension embedding and App Group entitlements on a real device.

## Not yet complete


- Face-safe eyelid/gaze animation and proper head/leaf/cape/limb rig.
- Authored multi-phase wake, stretch, turn, cape adjustment, playful movement and settle sequences.
- Full lifecycle/UI integration tests and physical-device visual/performance QA.
- Widget command delivery, timer synchronization, widget visual quality and physical-device QA remain to be validated. The latest source changes have not yet passed a fresh CI build.

## Latest update — 2026-12-23

- Energy pose selection derives from decayed Mori tendencies.
- Touch no longer switches energy pose.
- Action timestamp writeback and cooldown enforcement have regression coverage.
- First WidgetKit implementation and App Group snapshot synchronization are in the development branch.
- HealthKit authorization is initiated only by the explicit permission button in Mori after the full disclosure. The UI explains read scope, historical access, local processing, AI separation, and the difference between disabling app reads and revoking Apple Health permission. In-flight reads are invalidated on disable and refreshed on foreground return.
- Readiness estimates now require at least two independent baseline comparisons, with regression tests.
- Task and history swipe recognition now share 24pt / 1.75 thresholds, with QA documentation aligned.
- Worker request parsing now enforces a streamed 20 KB byte cap and validates the JSON root object.
- Both widgets support all three system sizes and interactive Start / Pause / Resume; snapshots preserve task ID and app language.
- Task and history rows now use the same 24 pt / 1.75 horizontal-intent swipe recognition settings. Primary-tab content top and bottom clearances are aligned.
- CI concurrency now preserves a running compiler job (`cancel-in-progress: false`) while allowing newer pending branch builds to replace stale queued runs.
- Added `PrivacyInfo.xcprivacy` for UserDefaults required-reason APIs and the AI chat user-content category.
- The three approved energy poses remain the only runtime artwork. Thinking uses continuous breathing/tilt/float motion on the active pose; independent pseudo-random idle-action scheduling and the unapproved fourth thinking image were removed.
- Seven-day baselines now require at least three observed days; RHR/HRV are reduced to per-day medians and overlapping sleep intervals are merged.
- Latest source commit at the time of this document update is `19641852966af6dbbe98286c5ad62d9da1d9edf7`. Run #395 is pending after #394 in the new CI concurrency group; older run #386 compiled the app but remains in unit tests. No new IPA is available until the latest source run completes successfully.
- Main remains unchanged; all work is isolated to `work/mori-life-system`.

## Native particle renderer — initial integration

- Added `MoriParticleView.swift` backed by `MTKView` and a native Metal pipeline; the old three-image SwiftUI pose renderer is no longer used by the Insights Mori view.
- Added `MoriParticles.metal`: a continuously animated 3-D particle body with two face-locked eyes formed from dedicated dark particle clusters. Breathing, orbital flow, inward thinking motion, outward response pulses, and energy-dependent motion are shader-driven.
- Particle cadence is reduced during active focus and the Metal view pauses when the host view is inactive. VoiceOver label, hint and touch action remain on the SwiftUI host.
- This is the first renderer integration, not final visual QA. The full-screen particle expansion/reverse-collapse transition, particle-state polish, thermal/battery profiling, and real-device validation remain outstanding. Do not treat this commit as a release-ready IPA until CI and device checks pass.
