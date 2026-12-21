# FocusClock / Mori — Project Brief for External Review

Last verified: 2026-12-21 13:55 UTC
Repository: https://github.com/sleepy177/FocusClock
Active development branch: `work/mori-life-system`
Stable branch: `main` (do not treat the development branch as released)

**This brief is the live review handoff for DeepSeek.** Re-read the branch and Actions links before each review; this file is updated after meaningful development batches.

## How to review this project

Please inspect the actual source on `work/mori-life-system`, not only this summary. Separate:
1. Verified facts from source code, commits, tests, and CI.
2. Inferences, each with a confidence estimate and evidence.
3. Recommendations, clearly marked as proposals.

Do not describe roadmap items as existing capabilities. Do not assume a successful simulator build proves real-device behavior, App Store readiness, signing, or user validation.

Useful links:
- Repository: https://github.com/sleepy177/FocusClock
- Active branch source: https://github.com/sleepy177/FocusClock/tree/work/mori-life-system
- Latest commit: https://github.com/sleepy177/FocusClock/commit/0ce4265e23e2a646ea3657deafd0371b9d5304da
- Latest CI run: https://github.com/sleepy177/FocusClock/actions/runs/50803309181
- Previous verified CI run for commit 15a8618: https://github.com/sleepy177/FocusClock/actions/runs/50796966672

## Product intent

FocusClock is intended to become a personal focus system, not merely a Pomodoro timer with a virtual pet. The long-term value hypothesis is that it can learn an individual's focus/interruption patterns and offer small, testable, optional adjustments before the next session (duration, segments, and break placement).

Mori is the product's embodied companion and interaction layer. The relationship should feel warm and trustworthy, but not like a supervisor, a noisy chatbot, or a reward-driven pet. Mori should be context-aware, consistent over time, interruptible, and restrained when the user is focusing.

Core product principle: the companion is the interaction carrier; measurable improvement in the user's own focus rhythm is the durable value hypothesis.

## Canonical Mori visual reference — mandatory

The user's latest uploaded design sheet (2026-12-21, 1444×1536; six action poses plus the three energy-state examples) is the **single canonical visual source of truth** for Mori. All previous or alternate character references are superseded. Do not mix designs or invent a redesigned Mori.

Visual identity to preserve exactly:
- Cream-white, soft rounded body and large gentle head.
- Dark, soft oval eyes; small leaf sprout on top of the head.
- Leaf-like side head covering with muted blue-gray to teal-green gradients.
- Teal/blue-green leaf cape around the neck and shoulders.
- Small warm-gold glowing star on the chest.
- Soft, low-saturation 2.5D / 3D-to-2D illustrative finish, gentle shadows, rounded proportions.

The sheet establishes both action variation and three energy poses:
- Low Energy / Rest & Recharge: curled or lying down, eyes closed, visibly resting.
- Balanced / Focus On: calm seated posture, attentive but quiet.
- High Energy / Keep Going: upright standing posture, open and lively.
Other poses in the sheet (small greeting/raised arm, seated eyes-closed, playful rolling, lying stretch, prone rest, seated observation) are action variations of this same character, not alternate character designs.

Asset and implementation rules:
1. Every existing and future Mori asset, pose, animation keyframe, transition, touch response, and illustration must derive from this exact reference sheet.
2. Preserve identity, face, proportions, leaf silhouette, cape, palette, chest star, material and shading. Only pose/action may vary.
3. Do not use image generation or ad hoc redraws to create a different interpretation of Mori.
4. When extracting individual poses, preserve the original silhouette and clean edges; do not crop away leaf tips, cape, feet, tail, or shadows unintentionally. The uploaded sheet is a reference atlas, not a production transparent sprite by itself.
5. If existing bundled assets differ from the canonical sheet, mark them as legacy and replace them incrementally from the canonical source. Do not claim the assets have been replaced until the repository actually contains and builds with the corrected assets.
6. Reviewers and contributors must check every proposed Mori visual against the canonical sheet before accepting it.

This is a hard product constraint, not an optional art direction suggestion. Avoid visual drift and rework.

## Implementation status — verified vs incomplete vs roadmap

### Present in the development source (not necessarily release-ready)

- Focus session timing, task records/history, and day/week/month statistics are present in the app.
- Mori has three energy pose assets/states (low/resting, balanced, high/standing) and a behavior model with actions such as rest, breathe, observe, curiousLook, stretch, adjustCape, acknowledgeTouch, and supportivePresence.
- Mori behavior inputs include focus context, interruption rate, task category/load, planned duration, readiness/confidence, and individual tendencies.
- Individual behavior state is persisted locally through app storage.
- The behavior engine has priority paths for app visibility/reduced motion, direct touch, active break, active focus, Quiet Mode, and autonomous behavior settings.
- A cooldown mechanism and influence values exist in the behavior-frame logic.
- A Live Activity / ActivityAttributes implementation exists in the repository.
- GitHub Actions generates the Xcode project, builds an unsigned app/IPA, and runs Mori behavior tests on a simulator.

### Implemented in code but not yet a complete, validated product loop

- HealthKit signals are read and fed into a basic readiness estimate. Current code includes sleep, resting heart rate, HRV SDNN, and activity-related inputs. This is not a clinically meaningful readiness measure.
- Some seven-day median aggregation exists, but HRV is not yet reliably restricted to a clean sleep-only window.
- Mori individual tendencies and action timestamps persist, but long-term continuity and all edge cases still need testing.
- Behavior unit tests are being expanded. The latest changes have not yet completed CI.
- Three energy poses exist, but a fully natural, continuous pose-to-pose transition has not been verified.
- Current character motion is primarily SwiftUI/programmatic motion over pose images; it is not a completed skeletal rig.

### Roadmap only — do not claim as implemented

- High-resolution, production-ready 2.5D / 3D-to-2D asset pipeline.
- Full 2D skeletal animation, facial rig/expressions, independent cape rig, and cape physics.
- A robust local personal baseline model using rolling 14/30/90-day windows.
- Confidence-gated personalized pre-session recommendations.
- User-feedback calibration of HealthKit signals.
- On-demand cloud AI explanations of personal trends.
- Long-term adaptive Mori personality/behavior beyond the current local state model.

## Latest development progress (2026-12-21)

Latest code commit: `6f0908c8144612f53e8b0490c1c9cf25fb5d035b`. Latest branch documentation sync is the commit that updates this brief.

Recent changes:
- `15a8618`: corrected influence handling through the autonomous cooldown fallback. CI run #208 completed successfully.
- `f1136569` / `13618db0`: separated pose selection from contextual activity and hardened idle scheduling against missing/future timestamps.
- `33a5e035`: added a regression test for idle rhythm with a future action timestamp.
- `f03421cc`: simplified pose-independent rest motion across all three poses.
- `61582cdf`: added a UIKit image-decoding fallback for bundled WebP resources. This is a compatibility fallback, not a resolution upgrade.
- `0ce4265e`: added 30 FPS cadence during active focus. Its Actions run #215 ended with a cancelled build job; do not treat it as a pass.
- `dc1d0a38`: documented the canonical visual rules. The latest uploaded reference sheet is 1444×1536 and remains in the user's ChatGPT Library; it has not yet been committed as a binary asset in this repository.
- `69ee3cce`: added `MoriEnergyBand`; low/balanced/high poses now derive from Mori's slowly decaying activity/rest tendencies rather than manual/HealthKit readiness or instantaneous activity. Home, detail sheet, and insights consume the derived pose level. Four regression tests cover the energy-band rules.
- `10fd34c3`: removed touch-triggered crossfades between energy poses. Touch feedback now remains within the selected pose.
- `365cca6c`: extracted action writeback into deterministic `MoriBehaviorEngine.recording(...)`; added tests that quiet-idle and repeated actions do not reset cooldown timestamps.
- `6f0908c8`: added an end-to-end policy test for action selection → action timestamp writeback → cooldown enforcement.

Visual asset audit:
- The current runtime files `FocusBuddyLow.webp`, `FocusBuddyBalanced.webp`, and `FocusBuddyHigh.webp` are each only 216×194. They remain legacy assets and have not been replaced.
- The root `FocusBuddyReference.png` is an older 1774×887 sheet, not the latest canonical 1444×1536 user sheet.
- Do not use the old atlas as the runtime sprite, and do not create an AI approximation. Replace the legacy WebP files only after high-resolution, alpha-clean poses are extracted from the exact latest canonical sheet and checked against it.

CI status:
- Run #217 for `dc1d0a38` completed successfully: app build, 22 Mori behavior tests, IPA packaging, and artifact upload all passed. This run predates the latest energy-pose and cooldown-writeback changes.
- Run #218 for `69ee3cce`, #220 for `10fd34c3`, and #221 for `365cca6c` have passed project generation and unsigned Release app build; Mori unit tests were still running at the latest check.
- Run #222 for current code `6f0908c8` was queued at the latest check. The latest code has not yet received a completed CI result.

Stable `main` remains at `41c4adc73f7888e806444b3792d71ef84c9ee17b`. Development remains isolated on `work/mori-life-system`; no merge has been made.

## Current technical design principles

1. Separate three layers:
   - Energy state: slow-moving, ideally stable across days.
   - Focus context: focus / break / idle / just-finished.
   - Instant behavior: blink, breathing, observe, touch response, stretch, cape adjustment.
2. Instant actions must be interruptible. Touch and explicit user actions should not wait for ordinary cooldown.
3. Cooldown is part of behavior semantics, not merely random-animation throttling.
4. Prefer contextual triggers over a timer that randomly plays actions every N seconds.
5. During focus, Mori should usually become quieter / reduce autonomous motion rather than visibly switch energy state for every short-term signal.
6. Use local deterministic statistics first. Do not make everyday Mori behavior depend on cloud inference.
7. Treat HealthKit as noisy contextual evidence, not diagnosis. Prefer resting heart rate as a background signal, down-weight HRV, use robust aggregation and personal baselines, and let explicit user feedback correct the model.
8. Live Activity should be a low-frequency state snapshot. A timer should progress on-device rather than requiring continuous app-side updates.
9. Suspend or reduce animation when backgrounded, under Reduce Motion, or under constrained power conditions.
10. Preserve existing Liquid Glass styling, Dock interactions, navigation transitions, and current app features.

## Recommended priorities

### P0 — validate the core loop
- Stabilize Mori's slow energy state and preserve it independently from instantaneous actions.
- Verify pose transitions and state continuity across app sessions.
- Finish cooldown/influence edge-case tests.
- Add a calm, non-judgmental post-session reflection.
- Ensure Live Activity uses low-frequency state updates and a self-updating timer.
- Build a minimal local personal baseline only after enough data exists; avoid strong recommendations before confidence is adequate.

### P1 — after the core loop is stable
- Optional pre-session structure suggestion (duration / segments / breaks), with accept/edit/ignore.
- Better HealthKit signal windows and user-feedback calibration.
- A lightweight 2D rig for body/head/cape motion, foreground only.

### P2 — only with evidence of user value
- Cape spring physics.
- On-demand cloud trend explanations.
- Cross-device expansion and richer personalization.

Defer full conversational AI, social leaderboards, complex task-management expansion, and elaborate facial animation unless user evidence demonstrates they are necessary.

## Questions for the reviewer

Please critique the actual repository and this staged roadmap. In particular:
1. Does the current code architecture genuinely separate energy pose, focus context, and interruptible instant actions? Identify concrete coupling and propose minimal refactors.
2. Are cooldown and timestamp semantics deterministic and testable? Identify missing edge-case tests.
3. What is the smallest credible personal-baseline model, and what minimum sample/confidence gates should prevent misleading recommendations?
4. How should HealthKit sleep, resting heart rate, and HRV SDNN be filtered and weighted without overclaiming physiological meaning?
5. What is the lowest-cost animation pipeline that can deliver believable transitions while preserving the supplied Mori design and battery life?
6. Which P0 items are necessary to test the product's durable value hypothesis, and which are distractions?
7. Identify regressions or risks to existing navigation, Liquid Glass, Dock, accessibility, app lifecycle, and Live Activity behavior.

For every claim about the current implementation, cite the exact file/path and relevant code symbol or commit. Label any unverified assumption.


## Home Screen widget — implementation in progress (2026-12-21)

A native WidgetKit Home Screen widget has been added on `work/mori-life-system`; it is separate from the existing Live Activity / Dynamic Island implementation.

- New `FocusHomeWidget.swift`: static WidgetKit configuration supporting systemSmall, systemMedium, and systemLarge.
- New `FocusWidgetSnapshot.swift`: Codable snapshot shared between the app and extension through App Group `group.com.focusclock.user.app`.
- New `FocusClock.entitlements` and `FocusWidget.entitlements`: matching App Group entitlement declarations.
- `FocusWidgetBundle.swift` now registers both the Home Screen widget and the existing Live Activity widget.
- `project.yml` includes the new sources and entitlement paths for both targets.
- `ContentView.swift` writes snapshots at session start, pause/resume, mode change, and session completion. The existing app timer remains the single source of truth; countdown and stopwatch labels use system timer text for on-device progression.
- The first iteration is display-only. Tapping the widget opens the app; it does not independently start or pause sessions. Do not add a second timer engine in the extension.
- Widget timeline refresh is explicitly requested on state transitions; WidgetKit still controls actual refresh scheduling.
- CI run for the widget changes is queued/in progress at the time of this update. Do not call the feature build-verified until the latest branch-head run completes. Simulator CI does not replace real-device validation.
- The widget currently uses a simple system-material presentation and text/iconography; it does not yet use Mori artwork. Do not substitute legacy low-resolution Mori assets or unapproved generated artwork.

Review points:
1. Verify both app and extension receive the same App Group entitlement and that XcodeGen embeds the extension correctly.
2. Verify small/medium/large layouts at actual iPhone widget sizes and both light/dark appearances.
3. Verify countdown, stopwatch, pause/resume, session completion, break sessions, and app relaunch synchronization.
4. Confirm that no Live Activity / Dynamic Island behavior or existing navigation, Liquid Glass, Dock, or timer logic regresses.
5. Keep interactive controls out of the widget until they can safely invoke the app's single source of truth via App Intents.
