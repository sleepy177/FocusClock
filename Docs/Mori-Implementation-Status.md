# Mori Implementation Status

Branch: `work/mori-life-system`

## Implemented in the current vertical slice

- Mori's own continuity is persisted locally: activity tendency, rest tendency, curiosity, interaction count, last interaction, and last meaningful action.
- FocusClock events update Mori independently: start, pause, resume, completion, interruption, and direct touch.
- User signals are assembled locally from the last seven days of focus records, recent interruption rate, current task category/load, planned focus duration, and optional HealthKit-derived readiness.
- HealthKit influence is confidence-aware. Manual readiness is deliberately assigned lower confidence than a sufficiently covered HealthKit snapshot. Raw HealthKit samples are not sent to a server.
- During focus, Mori selects a low-intensity supportive-presence action. During a break, it chooses a resting action. Quiet Mode suppresses autonomous behavior. The autonomy preference controls independent idle gestures.
- The idle scheduler includes breathing and observing beats plus state-driven curiosity, stretching, resting, and cape-adjustment actions. The `blink` behavior exists in the model, but is not scheduled until a face-safe eyelid layer is available.
- Mori appears on the focus screen, responds to touch, and opens a dedicated Mori interaction sheet. Its action state is also shared with the readiness and insights surfaces.
- The animation timeline targets 60 FPS while visible and pauses for Reduce Motion or when the focus-home Mori is covered by its detail sheet.
- Action intensity and grounding shadow response are driven by the behavior frame.

## Visual identity and animation constraints

- The current artwork remains intact; no face, leaf, cape, or limb is independently cut or rotated.
- The current repository still contains the original low-resolution WebP pose assets. The high-resolution transparent three-pose source has been recovered from the Library, but its individual high-resolution transparent crops have not yet been generated or added to the repository.
- Until a clean asset-layer pipeline is available, the renderer uses conservative full-character motion and shadow response. This is not the final rig, and it does not yet provide independent eyelid, head, leaf, cape, or limb articulation.
- Do not use the white-background reference sheet as a replacement runtime sprite. Do not use the animation showcase/moodboard as character source art.
- The high-resolution transparent source must be used to create identity-faithful pose assets and validated masks before a proper 2D/2.5D rig is attempted.

## Required validation

1. Focus start -> supportive presence; no proactive interruption.
2. Pause -> calm observation; resume -> supportive presence.
3. Completed focus -> individualized recovery/stretch action.
4. Interrupted focus -> settling action without disappointment or negative language.
5. Active break -> resting action.
6. High-confidence low/high readiness -> gentle rest/stretch bias; low-confidence or missing data -> no strong health-driven action.
7. Recent interrupted sessions and current task load influence behavior without becoming a score or diagnosis.
8. Touch -> acknowledge touch, update familiarity, and show the Mori detail space.
9. Quiet Mode -> no autonomous gestures.
10. Autonomous gestures disabled -> Mori remains quietly present.
11. App background / inactive -> animation pauses; return restores a coherent action.
12. Reduce Motion -> no continuous motion.
13. Confirm all artwork remains visually identical to the approved source at every transition.
14. Confirm 60 FPS target does not cause thermal or battery regression on real devices.

## Not yet complete

- High-resolution pose extraction and alpha-edge review.
- Proper head/eye/leaf/cape/limb rig with validated occlusion and attachment geometry.
- True eyelid and gaze animation.
- Authored multi-phase keyframe sequences for wake, stretch, turn, cape adjustment, playful movement, and settle.
- Automated unit tests cover core behavior policy, readiness confidence, motion suppression, and tendency decay. Full lifecycle/UI integration still requires device QA.
- Physical-device performance and visual QA.

## Latest update — 2026-12-21

- Energy-pose selection is now derived from Mori's own slowly decaying activity/rest tendencies via `MoriBehaviorEngine.energyBand(for:at:)`.
- Instantaneous activities (curious, resting, stretching, settling) no longer directly choose the low/balanced/high visual pose.
- The home presence, Mori detail sheet, and insights companion consume the derived energy pose.
- Four regression tests cover instant-activity independence, low/high thresholds, and decay back to balanced.
- The canonical 1444×1536 `IMG_7836.jpeg` remains in the user's Library and has not yet been added to the repository. The existing `FocusBuddyReference.png` is an older 1774×887 atlas and is not authoritative.
- The three bundled WebP poses remain legacy low-resolution runtime assets. They are not marked as replaced. High-resolution, transparent assets must be extracted from the exact canonical sheet before replacing them.
- Latest code commit: `69ee3cceae0aebd2369541e307335bc59b4222cc`. CI run #218 is still in progress; no device-test-ready claim is made.

