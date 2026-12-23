# Mori — Current Runtime Design

## Current source of truth — 2026-12-23

Mori is now a **single pure-black sphere with two clear white eyes**, following the minimal Grok Bot visual direction. This supersedes every earlier illustrated mascot reference.

### Non-negotiable appearance
- One sphere only. No leaves, sprout, cape, scarf, chest star, ears, limbs, tail, extra character objects, colored body tint, or decorative attachments.
- Body color is flat pure black. Eyes are white, rounded vertical pills, slightly tilted and placed above/right of the visual center.
- Keep the face recognizable at every size and during every transition.
- Resting state remains a clean sphere. Do not turn the idle character into a cloud of separate objects.
- Thinking and page entry/exit may use the native Metal particle representation of that same single sphere and its two eyes.

### Native implementation
- `ContentView.swift` owns the resting SwiftUI orb, screen composition, four health cards, card stacking/absorption sequence and keyboard-safe floating chat composer.
- `MoriParticleView.swift` owns the native MTKView lifecycle, particle geometry and frame cadence.
- `MoriParticles.metal` owns the one-body/two-eye particle renderer, face-locked gaze, blink, body motion, thinking vortex and transition expansion.
- The resting orb uses deterministic damped spring gaze response (reference constants k=170, d=18), subtle scale breathing and blinking. No random autonomous animation scheduler is used for this visual loop.
- Thinking and full-screen entry/exit use the same particle identity; the transition expands from the source-card position and reverses on close. It must feel like one living body extending into space, not an explosive burst.
- Health context, focus state, behavior continuity and AI conversation remain separate data systems. Health data is not sent through the rendering layer.
- Four health cards remain visible even before permission is granted. If no readable samples are available after a request, the UI must not claim that access is connected; explain that HealthKit does not disclose whether read access was denied.
- The four cards stack and are sucked into the central black-hole effect before the AI request begins.
- The floating composer must rise with the keyboard and keep the user's draft visible. Its text field expands vertically.
- Reduce Motion must reduce or pause continuous motion and bypass spatial expansion where appropriate. The renderer pauses when inactive.

## Historical assets — archived, not authoritative

The former illustrated character references, including `IMG_7836.jpeg` and the old 2048 × 2048 pose PNGs, are retained only as historical records of the previous design. They are **not** current visual references, must not be rendered at runtime, and must not guide new Mori design or animation work.

The MIT-licensed repository `ThePeeps191/grok-bot-characters` may be consulted for motion behavior and eye-expression principles only. Do not embed its web/SVG runtime in the native iOS app.
