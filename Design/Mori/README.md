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
