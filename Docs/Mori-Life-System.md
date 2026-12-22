# Mori Life System — Product & Engineering Specification

Status: Approved product direction; implementation specification  
Target branch: `work/mori-life-system`  
Visual source of truth: the user's original Mori reference artwork. The reference defines identity and appearance, not a limit on poses or actions.

## 1. Product definition

Mori is simultaneously:

1. A dynamic visual reflection of the user's changing condition and behavior.
2. An independent, continuous digital individual with its own rhythms, preferences, idle behavior, and interaction history.

User state influences Mori but does not completely determine Mori. Mori must never become a simple health indicator, productivity score, reward animation, or decorative pet.

## 2. Non-negotiable visual identity

- Preserve the supplied original character design exactly: silhouette, proportions, face, colors, leaf sprout, leaf-like side/cape forms, chest star, and soft illustration material.
- Do not redesign, regenerate, stylize into a different character, or replace it with a lookalike.
- The three supplied poses are reference poses and source material only. They are not the complete animation vocabulary.
- Rigging, segmentation, mesh deformation, and frame animation are allowed only when the rendered result remains recognizably identical to the approved source.
- No crude crops, guessed joints, visible seams, detached parts, or independently rotating pieces before occlusion and attachment geometry have been validated.
- Every new action must pass a visual identity review against the original reference.

## 3. User mapping inputs

### FocusClock behavioral data (first integration source)
- Focus session start, pause, resume, completion, interruption, and duration.
- Task association, task category, estimated duration, and completion state.
- Session timing and historical patterns.
- App foreground/background and interaction events where available and privacy-appropriate.

### HealthKit signals (opt-in, local-first)
Existing code currently queries sleep analysis, resting heart rate, HRV SDNN, and active energy, then evaluates a readiness snapshot. Treat these as optional signals, not diagnoses.
- Missing or denied data must not degrade Mori into a broken or inactive character.
- Do not infer medical conditions or make clinical claims.
- Do not upload raw HealthKit samples by default.
- Use trends and confidence/coverage, not one noisy measurement, to influence visual behavior.
- Health permission and data provenance must remain understandable and revocable.

## 4. Mori's independent individual state

Keep independent behavioral state separate from user-derived state. Candidate internal variables include:
- current activity / intention
- rest tendency and activity tendency
- curiosity / attention target
- recent action history and repetition avoidance
- interaction familiarity and response preference
- current action phase and recovery phase

These are animation/behavior parameters, not claims about real biological emotions or measurements. Persist only what is needed for continuity and user value.

## 5. State and decision pipeline

Use a deterministic, testable pipeline:

1. Collect timestamped source events and snapshots.
2. Normalize user signals over multiple time windows.
3. Estimate user condition with explicit confidence and data coverage.
4. Update Mori's independent state without overwriting it with the user's state.
5. Apply context gates (focus active, app visible, user interacting, quiet mode, reduce motion).
6. Select an action with cooldowns, interruption rules, and repetition avoidance.
7. Blend into the current action through authored transitions.
8. Record minimal continuity metadata.

Health and behavior inputs must never directly select a single pose in isolation. The same user condition can lead to different Mori actions depending on its own state and current context.

## 6. Animation architecture

Use a hybrid renderer:
- Procedural motion for breathing, blink timing, eye gaze, subtle balance, and small organic variation.
- Authored keyframe or skeletal animation for clear intentional actions such as stretching, yawning, looking around, adjusting the cape, approaching, and settling.
- High-quality frame sequences where deformation or occlusion cannot be achieved faithfully by a rig.
- Smooth transitions with preparation, action, and recovery phases.

Performance targets:
- Aim for a stable 30–60 FPS animation experience.
- Support 120 Hz presentation where the device and rendering pipeline permit it; do not promise that every animation will render at 120 FPS.
- Prefer time-based animation and state interpolation over fixed frame-count playback.
- Respect Reduce Motion, thermal state, battery, and app lifecycle.
- Do not run continuous animation in the background. Preserve continuity with timestamps and resume from a coherent state.

## 7. Interface architecture

- Focus tab: timer controls, active task, and concise live context remain the focus.
- Tasks tab: task management first; Mori does not appear here.
- Insights tab: records and trends first; Mori appears here to interpret patterns and connect data to the user's experience.
- Settings tab: app, account, privacy, HealthKit permissions, and Mori behavior preferences. HealthKit access can also be stopped from the health section in Mori's Insights detail space.
- Mori detail space: opened by tapping Mori, not by adding another bottom tab. It is a dedicated interaction/relationship space, not a settings screen.
- Do not place a dense record dashboard beside Mori on the focus home screen. Capture operational events automatically; put historical records and analysis in Insights.

## 8. MVP implementation order

1. Preserve the current stable app and the approved artwork.
2. Separate Mori's behavior model from the monolithic view code.
3. Define normalized focus events and a user-state snapshot.
4. Build an independent Mori state machine and deterministic action scheduler.
5. Feed existing focus/session/task data into that pipeline.
6. Adapt the existing local HealthKit readiness signals as optional, confidence-aware inputs.
7. Build a dedicated Mori detail space and make Mori the focus-home visual center without damaging existing navigation, glass materials, or transitions.
8. Expand the animation library only after the identity-safe asset/rig pipeline is validated.
9. Add tests for state transitions, missing data, permission denial, focus quiet mode, and action repetition.

## 9. Safety, privacy, and behavioral constraints

- HealthKit access is opt-in and read-only unless a future explicit feature requires otherwise.
- Local processing is the default. No raw health upload without a separate, informed opt-in.
- Never shame, punish, or display disappointment when a session is interrupted or the user's readiness is low.
- Mori must remain expressive and functional when HealthKit is unavailable.
- Suggestions must be grounded in sufficient history and communicate uncertainty.
- User-facing controls must allow disabling or reducing proactive behavior.

## 10. Acceptance criteria

- Mori's identity remains faithful to the original artwork across every new action.
- User state and Mori's independent state are separate and testable.
- Focus behavior affects Mori in context, not through a simplistic three-level pose switch.
- Health data is optional, local-first, and confidence-aware.
- Mori can initiate quiet autonomous idle behavior without requiring user input.
- Focus mode reduces interruption and suppresses unnecessary proactive behavior.
- Tapping Mori opens a dedicated detail/interaction space.
- Existing timer, tasks, insights, settings, Liquid Glass styling, and transitions remain intact.
- Every implementation change builds successfully before it is considered complete.
