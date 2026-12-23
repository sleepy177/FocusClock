# Mori Life System — Current Product & Engineering Specification

Status: Current runtime specification  
Target branch: `work/mori-life-system`  
Updated: 2026-12-23

## 1. Product definition

Mori is simultaneously:

1. A dynamic visual reflection of the user's changing condition and behavior.
2. An independent, continuous digital individual with its own rhythms, preferences, idle behavior, and interaction history.

User state influences Mori but does not completely determine Mori. Mori must never become a simple health indicator, productivity score, reward animation, or decorative pet.

## 2. Non-negotiable current visual identity

- Mori is one pure-black sphere with two clear white rounded pill eyes.
- The eyes sit slightly above and to the right of the visual center, with a subtle inward tilt. Gaze and blinking remain face-locked.
- No leaves, sprout, cape, scarf, chest star, ears, limbs, tail, extra character objects, colored body tint, or decorative attachments.
- Resting state is a clean sphere. Thinking and page entry/exit may render that same single sphere as native Metal particles; the body and two eyes must remain one coherent identity.
- Never use the former cream/leaf illustrated PNGs or composite artwork as current design references. They are historical only and are not runtime assets.
- The MIT-licensed `ThePeeps191/grok-bot-characters` repository may be used as a motion/eye-expression reference. Do not embed its web or SVG runtime in the native app.

## 3. User mapping inputs

### FocusClock behavioral data
- Focus session start, pause, resume, completion, interruption, and duration.
- Task association, task category, estimated duration, and completion state.
- Session timing and historical patterns.
- App foreground/background and interaction events where available and privacy-appropriate.

### HealthKit signals (opt-in, local-first)
The app may query sleep analysis, resting heart rate, HRV SDNN, and active energy, then evaluate a readiness snapshot. These are optional signals, not diagnoses.
- Missing, unavailable, or denied data must not degrade Mori into a broken or inactive character.
- HealthKit read authorization status is intentionally not exposed to apps. A successful authorization request does not prove that read access was granted.
- When no readable samples exist, do not claim that Health is connected. Keep the four health cards visible, show unavailable values, and explain the permission/data ambiguity accurately.
- Do not infer medical conditions or make clinical claims.
- Do not upload raw HealthKit samples by default.
- Use trends and confidence/coverage, not one noisy measurement, to influence behavior.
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

## 6. Animation and rendering architecture

- Resting orb: native SwiftUI single sphere, with deterministic damped spring gaze response (reference constants k=170, d=18), subtle scale breathing, gaze and blinking.
- Thinking and full-screen entry/exit: native SwiftUI + Metal particle renderer. One coherent particle body plus two face-locked eyes; no extra character structures.
- Particle motion is time-based and continuous. State changes may drive breathing, gaze, blink, touch ripples, thinking flow and response pulses.
- Card absorption uses a separate SwiftUI distortion shader and black-hole transition; it is an interface effect, not another Mori character part.
- Do not use an independent random scheduler for the visual loop. Deterministic state and time-based motion are preferred.
- Aim for stable 30–60 FPS. Support 120 Hz presentation where the device and rendering pipeline permit it; do not promise that every animation renders at 120 FPS.
- Respect Reduce Motion, thermal state, battery, and app lifecycle.
- Do not run continuous animation in the background. Preserve continuity with timestamps and resume from a coherent state.

## 7. Interface architecture

- Focus tab: timer controls, active task, and concise live context remain the focus.
- Tasks tab: task management first; Mori does not appear here.
- Insights tab: records and trends first; Mori appears here to interpret patterns and connect data to the user's experience.
- Settings tab: app, account, privacy, HealthKit permissions, and Mori behavior preferences. HealthKit access can also be stopped from the health section in Mori's detail space.
- Mori detail space: opened by tapping Mori, not by adding another bottom tab. It is a dedicated interaction/relationship space, not a settings screen.
- Mori detail layout retains the single orb, four health cards in a 2×2 grid, and a bottom floating chat composer.
- When the user sends a message, the four cards first stack and are then sucked into the central black-hole effect. The AI request begins only after the absorption sequence completes.
- The send sequence is single-flight and cancellable. Dismissing Mori during stacking or suction must cancel the pending sequence and must not submit a delayed request.
- The floating composer must follow the keyboard through safe-area behavior. The text field expands vertically so the user's draft remains visible.
- Permission and privacy explanations are necessary UI content; do not remove them merely to reduce labels.
- Do not place a dense record dashboard beside Mori on the focus home screen. Capture operational events automatically; put historical records and analysis in Insights.

## 8. Current native implementation

- `ContentView.swift`: screen composition, resting orb, four health cards, stack/suction sequence, floating composer and chat flow.
- `MoriParticleView.swift`: MTKView lifecycle, particle geometry and frame cadence.
- `MoriParticles.metal`: one-body/two-eye particle renderer, face-locked gaze, blink, body motion, thinking vortex, card suction distortion and transition expansion.
- `MoriLifeSystem.swift`: independent behavior state, energy band and action selection.
- `MoriAIService.swift`: AI request lifecycle and Worker-backed chat.
- `FocusWidgetIntents.swift`, `FocusWidgetSnapshot.swift`, and Live Activity files: shared timer state and widget/Live Activity integration.

Do not introduce a Mori WebView, embedded HTML renderer, Canvas2D runtime, or the former PNG character as a runtime fallback.

## 9. Safety, privacy, and behavioral constraints

- HealthKit access is opt-in and read-only unless a future explicit feature requires otherwise.
- Local processing is the default. No raw health upload without a separate, informed opt-in.
- Clearly state purpose, data scope, local/cloud handling, third-party handling, timing, and the consequences of declining permission.
- Never shame, punish, or display disappointment when a session is interrupted or the user's readiness is low.
- Mori must remain expressive and functional when HealthKit is unavailable.
- Suggestions must be grounded in sufficient history and communicate uncertainty.
- User-facing controls must allow disabling or reducing proactive behavior.
- AI chat consent is separate from HealthKit consent. Health data is not silently appended to Mori chat messages.

## 10. Acceptance criteria

- Mori remains one pure-black sphere with two white eyes in every state.
- Idle gaze uses smooth spring response; thinking and transition particles preserve the same identity.
- User state and Mori's independent state are separate and testable.
- Focus behavior affects Mori in context, not through a simplistic three-level pose switch.
- Health data is optional, local-first, confidence-aware, and never falsely described as connected when no readable samples exist.
- Four health cards remain visible when access has not been granted or data is unavailable.
- The card stack and suction finish before the AI request begins; closing the view cancels a pending sequence.
- Keyboard appearance raises the floating composer and keeps the draft visible.
- Existing timer, tasks, insights, settings, Liquid Glass styling, widgets and transitions remain intact.
- Every implementation change builds and passes unit tests before it is considered verified. Physical-device behavior remains unverified until tested on a device.
