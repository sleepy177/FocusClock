# Mori — Canonical Visual Reference

## Single source of truth

The only approved Mori visual reference is the user's `IMG_7836.jpeg`, uploaded on 2026-12-21 (1444 × 1536).

Important clarification from the user: this image is a **composite assembled from two earlier images**. It is a visual reference, not a high-resolution production asset, not a clean sprite atlas, and not a transparent source that can simply be dropped into the app.

The approved runtime PNGs are stored directly in the matching `Assets.xcassets` image sets. CI validates those files before XcodeGen; it no longer unpacks a root-level ZIP. The old root-level `FocusBuddyReference.png` is obsolete and must not be used as the design authority.

## Approved production assets

The user has personally inspected and approved three separate 2048 × 2048 transparent PNG poses:
- Low energy: curled/lying down, eyes closed.
- Balanced: calm seated posture.
- High energy: upright standing posture.

These approved files are the production assets. Preserve their identity and appearance exactly. Do not regenerate, redraw, restyle, crop into alternate poses, or add facial features, blush, extra leaves, ornaments or a redesigned green hood. The canonical reference remains `IMG_7836.jpeg`; the approved PNG package is the implementation source.

## Runtime assets

The user has personally reviewed and approved `mori_low_energy_2048.png`, `mori_balanced_2048.png`, and `mori_high_energy_2048.png` (each 2048 × 2048 RGBA PNG with alpha). The three approved images live directly under `Assets.xcassets/MoriLowEnergy.imageset`, `MoriBalanced.imageset`, and `MoriHighEnergy.imageset`. Chat thinking reuses the active approved pose with restrained whole-character breathing and tilt; it does not introduce an unapproved fourth artwork pose. The build workflow validates these paths and `project.yml` registers the Asset Catalog. Runtime integration is implemented on `work/mori-life-system`; CI verification is pending.

## Animation architecture

Slow energy pose (low/balanced/high) is separate from instant behavior (breathing, looking, touch response, stretching, cape adjustment). Instant actions must not cause energy-state crossfades. Full skeletal animation, independent eyelid/limb/cape articulation and cape physics are not yet implemented.


## Runtime design decision — 2026-12-23

The runtime Mori character has been superseded by the user's newer direction: a fully dynamic particle organism inspired by the fluid particle-AI visual language discussed on 2026-12-23. The former three approved 2048px character PNGs remain archived in the Asset Catalog; they are no longer rendered as the character.

The runtime is native SwiftUI + Metal:
- MoriParticleView.swift owns the MTKView lifecycle, accessibility and cadence.
- MoriParticles.metal owns the continuously moving 3-D particle body, face-locked eyes, depth, color and behavior-specific motion.
- Two clear eyes are mandatory and remain identifiable during the particle expansion.
- The full-screen transition expands from the source-card position and reverses on close. It must feel like a living body extending into space, not an explosive burst.
- HealthKit, focus context, Mori behavior continuity and AI conversation remain separate data/behavior systems; they drive the renderer but are not transmitted through the rendering layer.
- Reduce Motion bypasses the spatial expansion; active focus uses reduced frame cadence and the renderer pauses when inactive.

The older illustration reference still documents Mori's former identity and palette, but does not override the new particle-based runtime direction.
