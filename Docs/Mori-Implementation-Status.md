# Mori Implementation Status

Branch: `work/mori-life-system`

## Implemented in the current vertical slice

- Mori's continuity is persisted locally: activity/rest tendencies, curiosity, interaction count, last interaction and last meaningful action.
- FocusClock events update Mori independently: start, pause, resume, completion, interruption and direct touch.
- Local behavior inputs include recent focus records, interruption rate, task category/load, planned duration and optional HealthKit-derived readiness.
- HealthKit influence is confidence-aware. Raw HealthKit samples are not sent to a server. This readiness estimate is not a medical assessment.
- During focus, Mori selects low-intensity supportive presence; during breaks it selects rest-oriented behavior. Quiet Mode suppresses autonomous behavior.
- Idle behavior is rendered by the native Metal particle field: continuous breathing, orbital drift, gaze changes, automatic particle-eye blinking, touch ripples, stretching, resting, local flow, thinking vortices and response pulses.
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

The user has personally inspected and approved the three 2048×2048 RGBA transparent PNGs (`mori_low_energy_2048.png`, `mori_balanced_2048.png`, `mori_high_energy_2048.png`). The three approved 2048px PNGs remain in `Assets.xcassets` as archival/reference assets. They are no longer used as the runtime Mori renderer. The runtime character is now a native Metal particle organism; the Asset Catalog remains registered for other app assets.

## Animation status

The runtime renderer is MoriParticleView.swift + MoriParticles.metal. A 3-D particle body is depth-tested by Metal, with two dedicated face-locked particle eyes. Mori's identity cues are also particle-built: a curved top sprout, blue-grey/teal side leaves, a teal neck cape and a subtle chest star. Motion is continuous and shader-driven; chat phase, energy band, behavior action and focus activity alter the field. The particle transition expands from the measured source-card position and reverses on close. Reduce Motion bypasses the spatial expansion. This is a particle-organism design, not a skeletal rig.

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
13. Confirm the particle silhouette preserves the approved Mori identity cues, proportions and palette.
14. Confirm animation cadence does not cause thermal/battery regression on physical devices.
15. Validate widget snapshot updates across start, pause, resume, finish, break and relaunch.
16. Validate widget extension embedding and App Group entitlements on a real device.

## Not yet complete


- Visual tuning of particle density, depth, eye shape, gaze and organic movement on real devices.
- Further tune particle density, silhouette, leaf/sprout/cape definition, gaze and organic movement against the approved reference on real devices.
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
- The three approved image assets are retained for reference only; the runtime Mori renderer is now Metal particles. No random action scheduler or fourth illustration was introduced.
- Seven-day baselines now require at least three observed days; RHR/HRV are reduced to per-day medians and overlapping sleep intervals are merged.
- IPA builds are temporarily limited to manual dispatch and pushes to main; work-branch edits do not start builds before implementation is complete. No IPA is available for the current particle implementation yet.
- Main remains unchanged; all work is isolated to `work/mori-life-system`.

## Native particle renderer and expansion transition

- Added `MoriParticleView.swift` backed by `MTKView` and a native Metal pipeline; the old three-image SwiftUI pose renderer is no longer used by the Insights Mori view.
- Added `MoriParticles.metal`: a continuously animated 3-D particle body with two face-locked eyes formed from dedicated dark particle clusters. Breathing, orbital flow, inward thinking motion, outward response pulses, and energy-dependent motion are shader-driven.
- Particle cadence is reduced during active focus and the Metal view pauses when the host view is inactive. VoiceOver label, hint and touch action remain on the SwiftUI host.
- Replaced the previous DistortionWavesKit transition with an anchored Metal particle expansion and reverse-collapse. The transition begins at the source card, uses a source-size scale match, twists and spreads the particle body, then yields to the existing full-screen health/chat interface.
- The same particle renderer is used in the Insights card and full-screen Mori hero. The renderer is reduced to 30 fps during active focus and pauses when its host is inactive. System Reduce Motion bypasses the spatial expansion.
- Chat phases include idle, thinking, responding, failed and cancelled; particle color, swirl and pulse respond to these phases. Touch, gaze, blink, rest and stretch cues are shader-driven.
- Still outstanding: compile/test verification, real-device visual QA, battery/thermal profiling, and refinement of the particle silhouette. Do not treat this as a release-ready IPA until a fresh CI build and device checks pass.


## Latest implementation update — 2026-12-23

- Extended the Metal particle field beyond a generic sphere: the top sprout, paired side leaves, neck cape and chest star are now separate animated particle sub-structures. Eyes remain a dedicated face-locked particle cluster.
- The full-screen expansion now interpolates the entire particle organism, including both eyes, from the measured card center to a responsive full-screen hero anchor derived from the actual header and hero layout; collapse follows the same path in reverse.
- The swipe-to-delete action now uses the measured row-pill height for both its width and height, so the delete key is square and matches the pill's vertical dimension instead of appearing wider and shorter.
- The full-screen particle expansion/reverse-collapse and the existing full-screen chat/health content remain implemented in SwiftUI; compile-time and physical-device validation are still pending.
- Do not claim thermal/battery, real-device animation quality, HealthKit entitlement behavior under free Sideloadly signing, or widget command delivery as verified until tested on an actual device.


## Commercial and signing dependencies not included in this test IPA

- The current source has no account/authentication flow, cloud account sync, StoreKit subscription products, purchase restoration or paid-feature entitlement gate. Existing focus/task/behavior storage is local, with App Group sharing intended for widgets.
- These cannot be made production-functional by inventing configuration. A real identity provider/backend, cloud data contract, App Store Connect product identifiers/subscription group and signing capabilities are required before commercial release.
- The app target declares HealthKit and App Group entitlements, but an unsigned IPA does not prove the eventual Sideloadly provisioning profile will preserve them. Free Apple ID signing may not grant these capabilities; HealthKit reads and widget shared storage must be verified with the actual signed installation.
- The build can be used to validate the implemented local app experience, but it must not be represented as App Store release-ready until those external integrations and signing checks are completed.


## Superseding implementation note — 2026-12-23

The older visual-reference and animation paragraphs in this document are historical and must not be used as the current design specification.

### Current Mori source of truth
- Resting Mori: one pure-black ball with two white rounded pill eyes, implemented by `MoriOrbView`.
- Thinking and full-screen entry/exit: native Metal particle rendering in `MoriParticleView.swift` + `MoriParticles.metal`. The particle renderer builds one body and its two eyes; no leaf, cape, chest star, extra limbs, or multiple character objects.
- The Metal renderer currently uses fixed sampled particle positions with procedural sinusoidal motion, squash/stretch and thinking/response swirl. This is not yet the spring-driven SDF outline system in the MIT-licensed reference `ThePeeps191/grok-bot-characters`; that reference has been inspected for behavior guidance, not embedded as a web runtime.
- The detail page has four health cards in a 2×2 grid, an explicit permission explanation before HealthKit access, and a bottom safe-area-inset floating composer. The four cards stack and are absorbed before the AI submit callback begins. Keyboard movement, visual fidelity and transition continuity remain unverified until device testing.
- Task-row swipe reveal is delete-only as of commit `c4bf7671a5372d46d390e323d0e0a8ebd77e7f02`; task swipe horizontal-intent ratio is 1.75.

### Build status at this update
- #485 / run `51329966185`, commit `d0f056ed91bdb70208a1b75171dcffe4a2256b6c`: Release compile in progress after successful setup and project generation.
- #486 / run `51331946312`, commit `c4bf7671a5372d46d390e323d0e0a8ebd77e7f02`: queued.
- No current-commit IPA has been produced. Do not mark build, tests, packaging, upload, or physical-device behavior as passed without evidence.


## Latest Mori chat reliability change — 2026-12-23

- The four-card stack/absorption sequence is now represented by a cancellable MainActor task rather than two uncancellable delayed callbacks.
- Closing/dismissing Mori cancels an unfinished absorption sequence and resets its transient state, preventing a delayed AI request from being submitted after the view has closed.
- The composer send control and send handler reject additional sends while cards are stacking or being absorbed. AI submission still begins only after the full suction sequence.
- This source change is committed as `1a4322ec2033bf1078b881b9770f41c822f11aff`; compile and unit-test verification are pending.


## Source update — 2026-12-23

- Idle Mori remains one flat pure-black sphere. Its white eyes now use the Grok Bot upper-right placement and deterministic blink/gaze behavior.
- The latest idle gaze uses the reference damped spring constants `k=170`, `d=18` with deterministic target changes; no random action scheduler is used.
- The native Metal thinking/transition renderer now uses the same asymmetric eye centers and only renders one body plus two eyes. Unreachable multi-accent particle branches were removed.
- These changes are in `089ac82` and `dc1f225`; CI run #489 is queued. Physical-device visual verification remains outstanding.


## Latest HealthKit display correction — 2026-12-23

- A successful `requestAuthorization` call is not proof that HealthKit read access was granted. The current UI no longer equates `hasRequestedAuthorization` with "Connected".
- Four cards remain visible. With no readable samples, the UI shows unavailable values and explains that HealthKit intentionally does not expose read-denial status to apps. The "Check again" action refreshes queries; it does not falsely promise another system permission prompt.
- Source commit: `d0fc6d7ecc42c33854ab235a28eff1396d66c353`; CI run #490 is queued.


## Latest runtime and build update — 2026-12-23

- The resting orb now uses deterministic damped spring gaze and subtle scale breathing; the Metal thinking/transition renderer remains a single body plus two eyes.
- The card absorption sequence is cancellable and prevents duplicate sends.
- HealthKit read permission is not inferred from a successful authorization request. No-readable-data state is explicitly described and remains usable without HealthKit.
- The iOS 26 destructive delete tint has been increased while preserving the measured square delete surface.
- Current code commit `3f160595a9ae94f28c03e0601a52687a3b5b04c8`; latest CI run #493 is pending. Physical-device QA is still required.


## Latest Mori action model correction — 2026-12-23

- The old `adjustCape` action name was removed from the runtime model and replaced with `settle`, which better describes the single-orb body pulse.
- Existing persisted `adjustCape` values decode as `.settle`; newly encoded state uses `settle`. A migration test was added.
- Latest source HEAD `750323fa353f70ea94dc02d990c00884ea0e8a76`; CI #496 pending.


## Latest Mori dark-surface visibility update — 2026-12-23

- The resting pure-black orb has a hairline outline only in dark appearance. Metal particle rendering adds a very narrow near-black silhouette rim so the body remains visible against dark backgrounds while preserving a black center.
- Same single-body/two-eye identity; no additional character parts.
- Source commit `a05e4f70a3a0b27a1cbe87b4fb1630a6e7bc5e16`; CI #497 pending. Dark-mode and particle-state appearance still require physical-device visual confirmation.


## Mori particle and transition source completion — 2026-12-23

- The native Metal renderer now uses an analytic damped spring (k=170, d=18) to separate particles when thinking begins and gather them back during the response phase. The body remains one sphere; the two white eyes remain face-locked.
- Thinking particles gain visible spacing, tangent/bitangent orbital flow, and continuous motion rather than remaining a dense black ball. The response phase reverses the same spring before the SwiftUI orb handoff.
- The full-screen entry/exit bloom uses a wider per-particle curl path. The Metal fragment shader now preserves the near-black silhouette edge color instead of discarding it.
- While the composer is focused, the privacy/data-handling note collapses so the multiline draft has more of the keyboard-safe floating bar height. The note remains visible at rest.
- The four-card stack/suction sequence, black-hole center, native full-screen view, and safe-area inset composer remain in place. No old Mori illustration or web renderer is used.
- IPA packaging is gated behind the final [build-ipa] commit marker or manual workflow dispatch. Real-device visual and keyboard QA still require installation of that final IPA.


## Response handoff correction — 2026-12-23

- The response bounce is now driven by the decaying response spring rather than a persistent radial offset. Particles return to the exact base sphere before the idle orb transition.
- The final build uses a fresh concurrency lane; only the current source commit is the delivery candidate.


## Single-renderer continuous morph update

The current implementation keeps one Metal renderer for the compact avatar, fullscreen bloom, and expanded assistant avatar. The previous SwiftUI sphere / Metal particle opacity swap has been removed. Chat state is represented as a continuous pose tuple (particle separation, curl, eye height/width, gaze, and body pulse). When the phase changes, the coordinator samples the currently interpolated pose and retargets from that exact pose, so thinking, responding, failure, cancellation, and idle transitions are interruptible without resetting to a canned frame. Eyes ride the same vortex drift as the body instead of remaining visually pasted in place.

Fullscreen expansion is a continuous source-to-field-to-target trajectory: particles peel from the source orb, move through a screen-wide quasi-random gravitational swirl with radial ripples, then reassemble at the measured hero position. The Metal renderer uses 18,000 shell particles. This is source implementation only; compilation and physical-device visual acceptance remain required.

## Umbra mood-and-expression reference integration — 2026-12-23

The MetalForge Umbra / Curious character is now the reference for expressive pose behavior, not a replacement asset. Mori remains one pure-black spherical character with two white eyes and the native Metal renderer. The pose model now interpolates eye angle, spacing, vertical raise, asymmetry, gaze, eye opening, body lean, and body roll together with particle scatter/curl and body pulse. The existing `.curiousLook` and `.observe` behavior actions drive coordinated curious/attentive poses; the chat phases retain priority while thinking or responding. Action changes and chat-phase changes both retarget from the currently interpolated pose, preserving interruptibility.

The intent is to translate the reference's character logic (continuous eye-shape/gaze changes and whole-body posture) into a single Metal particle system. The web character, its assets, and its exported code are not embedded. Full visual acceptance still requires a compiled build and physical-device review; code changes alone do not prove that the character reads correctly at runtime.

## Cross-feature source audit — 2026-12-23

- Mori's Metal expression parameters now interpolate eye angle, spacing, height, width, asymmetry, gaze, body lean, and body roll together with the shell separation/curl pose. A phase/action retarget starts from the currently interpolated pose; no separate expression sprite or embedded MetalForge source is used.
- Mori's Health permission disclosure is attached above the full-screen detail layer so the permission prompt remains visible when launched from its health card. The hidden destination renderer pauses during the bloom and starts at handoff.
- Dismissing Mori immediately removes the detail view, cancelling any pending health-card suction sequence before it can submit an AI request. The disappearing view also clears transient consent UI and keyboard focus.
- The Metal build preflight compares all Swift and Metal uniform names/order and checks the cancellation-state declaration and new pose fields before invoking Xcode.
- The source audit does not establish animation quality on a physical iPhone. Full-screen coverage, particle legibility, touch interruption, Liquid Glass, and keyboard movement remain device acceptance checks.
