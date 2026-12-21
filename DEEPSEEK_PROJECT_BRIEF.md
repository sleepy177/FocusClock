# FocusClock / Mori — Project Brief for External Review

Last verified: 2026-12-21
Repository: https://github.com/sleepy177/FocusClock
Active development branch: `work/mori-life-system`
Stable branch: `main` (do not treat the development branch as released)

**This brief is the live review handoff for DeepSeek.** Re-read the branch and Actions links before each review. Separate verified implementation, incomplete work, and proposals.

## Product intent

FocusClock is intended to become a personal focus system, not merely a Pomodoro timer with a virtual pet. Its long-term value hypothesis is to learn an individual's focus/interruption patterns and offer small, testable, optional adjustments. Mori is a warm, trustworthy, context-aware companion: never a supervisor, noisy chatbot, or reward-driven pet. Core principle: help users find their own sustainable focus rhythm.

## Canonical Mori visual reference — strict constraint

The only approved visual reference is the user's uploaded `IMG_7836.jpeg` (1444×1536). The user has clarified that this file is a **composite reference assembled from two earlier images**, not a high-resolution production character asset. It must not be placed directly into the app as runtime artwork, and it must not be described as a recovered transparent sprite source.

Treat it as a visual specification only. Reconstruct three separate, high-resolution, transparent production poses from the design shown in this reference. Do not invent a new Mori or substitute an AI approximation that drifts from the reference.

Preserve:
- Cream-white, soft rounded body and large gentle head.
- Dark soft oval eyes and the exact small top leaf sprout shown in the reference.
- Blue-gray to teal-green leaf-like side head silhouette.
- Layered teal/blue-green leaf cape around the neck and shoulders.
- Original face, body proportions, palette, silhouette, shading and material.
- Do not add facial features, blush, extra leaves, ornaments, or a redesigned green hood.

Required independent poses:
- Low energy: curled/lying down, eyes closed, visibly resting.
- Balanced: calm seated posture.
- High energy: upright standing posture with the pose shown in the reference.

The image is a composite visual reference, not a production sprite atlas guaranteed to contain clean, independently extractable alpha assets. Do not crop it blindly or assume its component images can be separated losslessly. Reconstruct the assets carefully and validate each pose against the reference before integrating. If fidelity cannot be established, stop rather than shipping a visually incorrect asset.

## Implementation status

### Present in development source (not release-validated)
- Focus timing, task records/history, and day/week/month statistics.
- Mori behavior model, local continuity state, energy-band pose selection, touch response and cooldown writeback.
- HealthKit signals are processed locally for a basic confidence-aware readiness estimate; this is not medical or clinically validated.
- Live Activity / Dynamic Island implementation.
- First WidgetKit home-screen widget implementation for small, medium and large families. It shares a snapshot through an App Group and reads the app's existing timer state; it is display-oriented and does not yet provide direct start/pause controls.

### Implemented but incomplete
- Energy poses derive from Mori's slowly decaying activity/rest tendencies, not instantaneous activity or raw readiness.
- Touch feedback does not switch energy poses.
- Deterministic action timestamp writeback and cooldown regression tests.
- Widget target, App Group configuration and timer snapshot synchronization have been added, but full CI, IPA packaging and real-device validation are not yet confirmed.
- Existing character animation is primarily SwiftUI/programmatic movement over full-pose images. There is no completed skeletal rig, independent cape/limb articulation, or true eyelid animation.

### Not implemented / roadmap
- Three production-quality high-resolution transparent Mori pose assets.
- Face-safe blink/eye rig, head/leaf/cape/limb rig, cape physics and authored multi-phase keyframe sequences.
- Full lifecycle/UI and physical-device QA.
- Robust local personal baseline model and confidence-gated recommendations.
- Optional cloud AI explanations of personal trends.

## Asset audit

The runtime files `FocusBuddyLow.webp`, `FocusBuddyBalanced.webp`, and `FocusBuddyHigh.webp` remain legacy 216×194 assets in the app. The user has personally reviewed and approved the supplied replacement package: `mori_low_energy_2048.png`, `mori_balanced_2048.png`, and `mori_high_energy_2048.png`, each 2048×2048 RGBA with transparency. Visual identity acceptance is complete. The approved PNG binaries are present in the working session but are not yet committed to the repository or referenced by the app. Do not call this runtime integration complete until the binaries are committed, the loader/project resources are updated, and a new CI run passes. The old root `FocusBuddyReference.png` is obsolete; `IMG_7836.jpeg` remains the canonical visual reference.

## Recent code work

- `MoriEnergyBand`: low/balanced/high pose state derives from decayed Mori tendencies.
- Touch no longer causes cross-energy-pose crossfades.
- `MoriBehaviorEngine.recording(...)` writes meaningful action timestamps deterministically; quiet-idle and repeated actions do not reset cooldown.
- Regression tests cover energy-band policy and action → timestamp writeback → cooldown.
- WidgetKit extension and App Group snapshot synchronization have been added on the development branch.
- `FocusWidgetSnapshotTests` now covers idle defaults, Codable round-trip of timer state, and paused-stopwatch frozen-time preservation.
- The app now republishes the widget snapshot on initial appearance after stored state is loaded and again when returning to the active scene, after reconciling the timer clock. This addresses stale widget data after app relaunch/background restoration; real-device behavior still needs validation.
- Main remains stable; do not merge development work without explicit release validation.

## CI — latest known state

Latest development commit with source/test changes: `6a3446dfb6566747b9ebdb6d5d7ca7d47bffa598`.
- Run #229 (`be38da46`) completed successfully: XcodeGen, Release App build, Mori behavior unit tests, IPA packaging and artifact upload all passed. A `FocusClock-IPA` artifact exists for that run. This validates that earlier WidgetKit target configuration built and packaged; it does not validate the later widget registration/timer-sync/test additions.
- Run #231 (`b9599d23`) has passed XcodeGen and Release App build; Mori behavior tests were still running at last inspection, with IPA packaging pending.
- Run #237 (`6a3446df`) is queued and includes the new widget snapshot regression tests. Its outcome is not yet known.
- Documentation-only pushes are now excluded from the build workflow, and CI concurrency is configured to keep only the newest source revision per branch.
- Do not claim the latest branch has a completed green CI or a verified latest IPA until run #237 succeeds.

## Review checklist for DeepSeek

1. Read the current branch source, not stale line counts or this summary alone.
2. Check WidgetKit target embedding, App Group entitlements on both targets, and snapshot updates across start/pause/resume/finish/relaunch.
3. Check that the widget does not introduce a second timer or regress Live Activity.
4. Check gesture conflicts, navigation transitions, Liquid Glass consistency, Dock scrolling, history swipe/delete, interrupted-session dismissal, localization and layout.
5. Check Mori energy-state and cooldown tests.
6. Treat all three low-resolution WebP files as legacy until identity-faithful replacements pass visual review.
7. Clearly distinguish code presence, CI success, simulator behavior, physical-device validation and release readiness.
