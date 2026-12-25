# FocusClock / 知序 — Cross-session project handoff

The owner wants Dot and every FocusClock project/development window to share the same requirements and progress, rather than rely on separate chat memories.

## Before work
1. Confirm the current working branch HEAD, then read `Docs/PROJECT-CONTEXT.md` (newest entry first) and `Docs/Interface-QA.md` (newest user references and acceptance criteria first). Treat the latest explicit owner directions as authoritative; the documentation records actual source and verification status, not an assumption that all changes are accepted.
2. Check the latest actual GitHub Actions source commit, run and artifacts. Distinguish device-target compilation, source-only checks, and the owner's real-device acceptance. Never claim that a compiled IPA proves the requested visual effect.
3. Work only on `work/mori-life-system`. Coordinate to avoid simultaneous edits. Never modify or merge `main` without explicit authorization.

## Owner's visual direction (2026-12-25, 17:02 Beijing)
- Use **only iOS 26 and iOS 27** as Apple visual design references for FocusClock. On current systems align controls, interaction, and materials with Apple's current Liquid Glass design language. Preserve the owner's explicit preferences including the progressive edge blur seen on iOS 26. Do not use older iOS styling as the reference for modern UI.
- This limits visual references, not implementation choices. Select public APIs and underlying code for functionality, compatibility, safety and performance. Keep older-system fallbacks without degrading current hardware or overriding the user's material and accessibility preferences.

## Non-regression acceptance checklist (owner repeated these existing requirements at 17:06–17:18 Beijing)
- Mori opens on health cards only, with live avatar, composer and necessary permission controls. Keep existing chat history accessible by an explicit control, not auto-displayed on entry. On a real accepted send, AI/local thinking starts immediately; visible health cards travel from their measured geometry to the actual orb with continuous tidal strain, curved infall and restrained optical dispersion. Do not substitute a stacked scale/fade, painted card or fake thinking phase. Entry and return use the same physical optical wave and stable particle population; no unconsented health sharing. User explicitly repeated this earlier requirement because it was missed, not a new optional feature.
- The four Dock pages must remain in their chosen theme without a white/blank flash, text doubling, ugly masks or cuts. Check rapid retarget, gesture ownership, native glass and their opaque underlays. Tops/bottoms graduate into controls via real scroll-driven blur. Do not remove user-approved motion to suppress a bug.
- Tapping any actual day, week-row date or month-calendar cell to open its record detail uses the same native matched source/destination expansion style as New Task; return to that same control. Preserve the already praised New Task implementation. No unrelated layered copy, static screenshot or arbitrary center zoom.
- In every affected layout review the actual view ordering, hit-testing and accessibility, clipping/alpha composition, text readability, dark/light/custom theme and Reduce Motion. No accidental cover that swallows controls or leaves labels over the orb. These are enduring regression gates, not one-off polish.

## At each change / handoff
- Record user design links and feedback in `Docs/Interface-QA.md` with the original URL, whether the original reference was accessible, useful implementation choices and acceptance criteria. Do not silently omit a new user direction or pretend an unavailable post was read.
- Record meaningful implementation progress and outstanding defects in the newest section of `Docs/PROJECT-CONTEXT.md`: source commit, actual CI run/outcome and artifact, pending work, real-device limitations, and superseding user instructions. Update both docs when appropriate so future windows start from the same facts.
- Prefer Apple public native SwiftUI/UIKit/Metal APIs, preserve original interaction and user privacy. User's current maximum IPA size is 500,000,000 bytes; no arbitrary padding or removal of useful effects. Preserve the required timer ring, notification-like reversible real motion and safety, same-particle solid Mori (latest owner direction: original quiet pearl sphere with dark oval eyes, replacing the black appearance), and explicit privacy choices. No private Apple APIs or unauthorized assets.
- **No autonomous demo builds or recordings; no simulator tests, simulator UI tests, simulator screenshots, or simulator recordings** unless the owner expressly changes this requirement. Use source-only checks, device-target Release compilation, ZIP/SHA integrity and owner real-device acceptance. Give the owner only a verified IPA and direct GitHub artifact link when delivering builds, not supporting archives.
- Current goal: release candidate suitable for App Store review preparation by January 1, 2027, 08:00 Beijing time. Do not submit, pay, or claim Apple approval without separate authorization. Retain unsigned IPA for the owner's existing signing workflow.

The shared repository documents are the project source of truth. Chat summaries and automated task notes should point to them rather than replace them.
