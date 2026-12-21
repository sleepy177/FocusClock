# Mori Implementation Status

Branch: `work/mori-life-system`

## Implemented in the current vertical slice

- Mori's continuity is persisted locally: activity/rest tendencies, curiosity, interaction count, last interaction and last meaningful action.
- FocusClock events update Mori independently: start, pause, resume, completion, interruption and direct touch.
- Local behavior inputs include recent focus records, interruption rate, task category/load, planned duration and optional HealthKit-derived readiness.
- HealthKit influence is confidence-aware. Raw HealthKit samples are not sent to a server. This readiness estimate is not a medical assessment.
- During focus, Mori selects low-intensity supportive presence; during breaks it selects rest-oriented behavior. Quiet Mode suppresses autonomous behavior.
- Idle behavior includes breathing/observing beats and state-driven actions. The blink model exists, but true eyelid animation is not implemented.
- Mori appears on focus, responds to touch and opens a dedicated interaction sheet. State is also consumed by readiness/insights surfaces.
- Energy pose is separated from instantaneous behavior: low/balanced/high derives from slowly decaying Mori tendencies.
- Touch feedback no longer crossfades between energy poses.
- Action recording is deterministic; quiet-idle and repeated actions do not reset cooldown timestamps.
- The app has a WidgetKit home-screen extension with small/medium/large families, matching App Group entitlements, shared timer snapshots, interactive Start / Pause / Resume AppIntent controls, command consumption and timer restoration on cold launch. CI and physical-device validation are pending.

## Canonical visual reference and asset status

The only approved visual reference is the user's `IMG_7836.jpeg` (1444×1536). The user clarified that it is a composite made by combining two earlier images; it is **not** a high-resolution production sprite sheet or a clean transparent source.

Use it as a visual specification only. Reconstruct three separate transparent production poses while preserving exact character identity, proportions, top sprout, side leaf silhouette, layered cape, face, palette and shading. Do not add features or redesign the character. Validate each pose against the reference before integrating.

The user has personally inspected and approved the three 2048×2048 RGBA transparent PNGs (`mori_low_energy_2048.png`, `mori_balanced_2048.png`, `mori_high_energy_2048.png`). Their ZIP is committed at repository root on `work/mori-life-system`; CI unpacks it before XcodeGen. `project.yml` registers the three PNGs as app resources and `FocusBuddyArtwork` loads them by their new names. Runtime integration is implemented; fresh CI verification is pending. The old root `FocusBuddyReference.png` is obsolete.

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
- Widget command delivery, timer synchronization, widget visual quality and physical-device QA remain to be validated.

## Latest update — 2026-12-21

- Energy pose selection derives from decayed Mori tendencies.
- Touch no longer switches energy pose.
- Action timestamp writeback and cooldown enforcement have regression coverage.
- First WidgetKit implementation and App Group snapshot synchronization are in the development branch.
- The user-reported widget and UI regressions are being addressed on the development branch: interactive widget controls and shared command handling, horizontal seven-day theme-colored bar chart, smaller delete controls, explicit insights scroll viewport, immediate selected-swatch tint, and a persistent tint underlay for Liquid Glass controls. These changes are implemented in source but not yet CI-verified.
- Latest source/test commit: `6a39bc077b3ec99de8ee6e274735d2812138059b`. Run #256 (ID `50828108732`) passed asset extraction and XcodeGen but was cancelled during Release compilation when the final Insights scroll-cadence commit arrived. Run #257 (ID `50828195508`) is pending for the latest revision. No new IPA is available yet.
- Main remains unchanged; all work is isolated to `work/mori-life-system`.
