# Mori — Canonical Visual Reference

## Single source of truth

The only approved Mori visual reference is the user's `IMG_7836.jpeg`, uploaded on 2026-12-21 (1444 × 1536).

Important clarification from the user: this image is a **composite assembled from two earlier images**. It is a visual reference, not a high-resolution production asset, not a clean sprite atlas, and not a transparent source that can simply be dropped into the app.

The image remains in the user's ChatGPT Library and is not yet committed to this repository. The old root-level `FocusBuddyReference.png` (1774 × 887) is obsolete and must not be used as the design authority.

## Required production assets

Reconstruct three separate high-resolution transparent poses from the canonical reference:
- Low energy: curled/lying down, eyes closed.
- Balanced: calm seated posture.
- High energy: upright standing pose as shown in the reference.

Preserve the exact identity: cream-white rounded body, dark oval eyes, original small top sprout, blue-gray/teal side leaf silhouette, layered teal cape, original proportions, palette, shading and material.

Do not add facial features, blush, extra leaves, ornaments or a redesigned green hood. Do not substitute an AI-generated character that merely looks similar. Validate each pose against the reference before integration. If fidelity is uncertain, do not ship the asset.

## Runtime assets

The bundled `FocusBuddyLow.webp`, `FocusBuddyBalanced.webp` and `FocusBuddyHigh.webp` are legacy 216 × 194 assets and have not been replaced. They must remain identified as legacy until all three replacement poses pass visual and alpha-edge review.

## Animation architecture

Slow energy pose (low/balanced/high) is separate from instant behavior (breathing, looking, touch response, stretching, cape adjustment). Instant actions must not cause energy-state crossfades. Full skeletal animation, independent eyelid/limb/cape articulation and cape physics are not yet implemented.
