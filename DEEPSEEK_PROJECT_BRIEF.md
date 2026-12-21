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
- WidgetKit home-screen widgets for small, medium and large families. They share timer state through the App Group and now expose Start / Pause / Resume AppIntent controls that hand commands back to the app; fresh CI and physical-device verification are pending.

### Implemented but incomplete
- Energy poses derive from Mori's slowly decaying activity/rest tendencies, not instantaneous activity or raw readiness.
- Touch feedback does not switch energy poses.
- Deterministic action timestamp writeback and cooldown regression tests.
- Widget target, matching App Group entitlements, shared timer snapshot, one-shot command bridge, cold-launch timer restoration and interactive controls are implemented in the development source. CI build/test and physical-device validation are pending.
- Existing character animation is primarily SwiftUI/programmatic movement over full-pose images. There is no completed skeletal rig, independent cape/limb articulation, or true eyelid animation.

### Not implemented / roadmap

- Face-safe blink/eye rig, head/leaf/cape/limb rig, cape physics and authored multi-phase keyframe sequences.
- Full lifecycle/UI and physical-device QA.
- Robust local personal baseline model and confidence-gated recommendations.
- Optional cloud AI explanations of personal trends.

## Asset audit

The user has personally reviewed and approved the replacement package: `mori_low_energy_2048.png`, `mori_balanced_2048.png`, and `mori_high_energy_2048.png`, each 2048×2048 RGBA with transparency. The ZIP is committed at repository root on `work/mori-life-system`; the workflow unpacks it before XcodeGen. `project.yml` registers all three PNG resources and `FocusBuddyArtwork` now loads the PNG names instead of the legacy WebP files. Runtime integration is implemented; a fresh CI build/test run is pending. The old root `FocusBuddyReference.png` is obsolete; `IMG_7836.jpeg` remains the canonical visual reference.

## Recent code work

- `MoriEnergyBand`: low/balanced/high pose state derives from decayed Mori tendencies.
- Touch no longer causes cross-energy-pose crossfades.
- `MoriBehaviorEngine.recording(...)` writes meaningful action timestamps deterministically; quiet-idle and repeated actions do not reset cooldown.
- Regression tests cover energy-band policy and action → timestamp writeback → cooldown.
- WidgetKit extension and App Group snapshot synchronization have been added on the development branch.
- `FocusWidgetSnapshotTests` now covers idle defaults, Codable round-trip of timer state, and paused-stopwatch frozen-time preservation.
- The app republishes the widget snapshot after timer lifecycle changes, restores an active/paused timer from the shared snapshot on cold launch, and consumes widget commands on launch, scene activation and the app ticker. Widget start/pause/resume buttons are present in all three widget families; the command bridge has a one-shot unit test.
- Weekly insights now use a seven-column horizontal bar chart: days with records use the current theme color, days without records have no accent fill. Delete controls were reduced, the insights navigation/scroll viewport was made explicit, and selected color swatches derive their tint from the bound selected hex value.
- Tinted Liquid Glass surfaces now receive a subtle persistent color underlay so their intended color is visible before touch, rather than appearing only after interaction.
- Main remains stable; do not merge development work without explicit release validation.

## CI — latest known state

Latest development commit with source/test changes: `6a3446dfb6566747b9ebdb6d5d7ca7d47bffa598`.
- Run #229 (`be38da46`) completed successfully: XcodeGen, Release App build, Mori behavior unit tests, IPA packaging and artifact upload all passed. A `FocusClock-IPA` artifact exists for that run. This validates that earlier WidgetKit target configuration built and packaged; it does not validate the later widget registration/timer-sync/test additions.
- Run #231 (`b9599d23`) has passed XcodeGen and Release App build; Mori behavior tests were still running at last inspection, with IPA packaging pending.
- Run #237 (`6a3446df`) is queued and includes the new widget snapshot regression tests. Its outcome is not yet known.
- Documentation-only pushes are now excluded from the build workflow, and CI concurrency is configured to keep only the newest source revision per branch.
- The Mori PNG integration push triggered run #242 (ID `50824531142`); its final status must be checked before claiming build verification or a new IPA.

## Review checklist for DeepSeek

1. Read the current branch source, not stale line counts or this summary alone.
2. Check WidgetKit target embedding, App Group entitlements on both targets, and snapshot updates across start/pause/resume/finish/relaunch.
3. Check that the widget does not introduce a second timer or regress Live Activity.
4. Check gesture conflicts, navigation transitions, Liquid Glass consistency, Dock scrolling, history swipe/delete, interrupted-session dismissal, localization and layout.
5. Check Mori energy-state and cooldown tests.
6. Treat the three WebP files as legacy; the user-approved transparent PNG replacements are now wired into the development build pipeline.
7. Clearly distinguish code presence, CI success, simulator behavior, physical-device validation and release readiness.
