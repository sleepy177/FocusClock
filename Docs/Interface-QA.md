# Interface QA — Mori Life System Development Branch

Date: 2026-12-21  
Branch: `work/mori-life-system`

## Confirmed source-level findings and changes

### Task board
- Task rows previously displayed several secondary fields at once: category, priority label, duration, timer mode, cognitive load, due date, and a trailing `arrow.up.right` glyph. The trailing glyph had no clear action label and could be mistaken for an unrelated control.
- Simplified the row to task title, a compact text priority indicator only when priority is non-normal, optional category, and estimated duration.
- Removed the unexplained trailing navigation glyph.
- Kept due date, timer mode, and cognitive-load values in the task editor and task model; they were not deleted from stored task data.
- Completed tasks retain a clear completion mark and remain editable/reopenable through the context menu.

### Swipe interaction
- Increased the swipe recognizer's minimum movement threshold from 12 to 16 points.
- Tightened horizontal intent recognition from 1.25/1.35 to 1.5 times vertical movement.
- The purpose is to reduce accidental horizontal row movement while the user is vertically scrolling the task list. The swipe-to-delete confirmation and existing spring/morph animations remain in place.

## Source inspection notes

- The TaskBoard row implementation did not contain an `alarm` or `alarm-clock` SF Symbol. The unclear trailing `arrow.up.right` was removed; the high-priority alert icon was replaced with a localized text badge.
- The timer symbol in the historical day-detail record summary is a semantic session-count label, not a task-board control.
- Task editor's duration wheel intentionally disables parent scrolling while the wheel itself is being dragged. This behavior still requires physical-device usability verification.

## Required runtime QA before merge

The unsigned IPA build alone cannot verify touch feel or visual rendering. Test on an iPhone:
1. Vertical scroll through a long task list; ensure it never opens swipe actions accidentally.
2. Horizontal swipe on a task row; ensure the row opens smoothly and another open row closes.
3. Confirm-delete timeout, cancel/close behavior, and deletion persistence after relaunch.
4. Open task editor, scroll the sheet, drag duration wheels, dismiss keyboard, and save.
5. Switch tabs repeatedly while a row is open; verify no stuck offset or stale swipe state.
6. Test small and large iPhone layouts, light/dark appearance, Liquid Glass and frosted modes.
7. Check Dock horizontal interaction and page transitions separately; do not alter them without reproducing a defect.

## Non-regression requirements

- Preserve existing Liquid Glass materials, Dock behavior, timer controls, task persistence, and navigation.
- Do not remove task model fields or historical records as part of visual simplification.
- Keep all changes on the development branch until build and runtime verification pass.
