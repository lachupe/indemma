---
id: "FIX.2115"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "window_move_resize_smoke"}
topic_plan: "self"
fast_check: "window_move_resize_smoke"
deep_check: "none: the smoke drives three screen sizes"
landed: "75fd1545a1a0 2026-12-28"
landed_work: "3adf3481da88"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Bugfixing", "Live session bugs", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["window_move_resize_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-111.md", "landed": "75fd1545a1a0 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2115 — A dragged window can cover the toolbox column's buttons
## Goal and scope

Request: found by the independent review of FEAT.828 on 2026-12-27 (feat/comms-see-through-1227b @ a293b43d11), not reported by the user.
Outcome: a dragged or remembered window leaves the toolbox column's buttons free.

Cause: `WindowFrame.bounds_in` (src/runtime/hud/window_frame.gd:159) lets a moved window reach the screen's right edge. The default place
uses `window_area()`, which leaves the toolbox strip out. A pinned Communications window left there stays over the buttons past Escape.

## Acceptance

- No movable window can be dragged over the shown toolbox column, and a kept place from before the column is moved clear of it.
- With the column hidden, windows may use the whole width.

## Validation

window_move_resize_smoke: drag to the right edge with the column shown and hidden, and restore a kept place under the column.

## Decisions and evidence

Read in the code; not tried in the running game. The player can drag the window away or double-click its head today.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: one owner for the area windows may stand in, for the default and the moved place
Blockers / unverified: whether the user wants windows kept off the column

## Independent review 2026-12-28 · 3adf3481da88 · small-fixes-review

- reviewer: small-fixes-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 3adf3481da88
- verdict: land
- check: window_move_resize_smoke
- remaining: two native dialogs (data program, request picture) can be dragged over the column while open
- source: <storage>/readings/hardening-five-1227/review-2115-2146.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Independent review 2026-12-28 · 85b10b337868 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 85b10b337868
- verdict: land
- check: window_move_resize_smoke
- source: storage/topics/bugfixing-1224b/review-independent-108.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 3adf3481da88 · small-fixes-review

- reviewer: small-fixes-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: 3adf3481da88
- verdict: land
- check: window_move_resize_smoke
- remaining: two native dialogs (data program, request picture) can be dragged over the column while open
- source: <storage>/readings/hardening-five-1227/review-2115-2146.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec: Bugfixing built the same fix by mistake (fix/2115-window-toolbox-1228, dropped, never to land). What lands is fix/window-corpse-1228 @ 3adf3481da of Live session bugs. Bugfixing's pickup of 13:10 had overwritten their hand-over; this puts their review and hand-over back as they were.

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: window_move_resize_smoke
- source: storage/topics/bugfixing-1224b/review-independent-111.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
